import 'dart:async';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:path/path.dart';

import 'sqlite3_isolate_database_executor.dart';

/// An abstract class that provides base functionality for SQLite database access.
///
/// This class can be extended to create different database providers with their
/// own specific tables and configurations. It supports both direct database
/// access and isolated execution for thread safety.
abstract class BaseSqlite3DatabaseProvider {
  /// The SQLite database instance (only used in non-isolated mode).
  Database? _database;

  /// The isolated database executor (only used in isolated mode).
  Sqlite3IsolateDatabaseExecutor? _isolateExecutor;

  /// Whether to use isolated execution for database operations.
  final bool _inIsolate;

  /// Whether to enable debug logging for isolated operations.
  final bool debugLogging;

  /// Constructor that allows configuration of isolation mode.
  /// [inIsolate] - Whether to use isolated execution.
  /// [debugLogging] - Whether to enable debug logging.
  ///
  BaseSqlite3DatabaseProvider({
    bool inIsolate = false,
    this.debugLogging = false,
  }) : _inIsolate = inIsolate;

  /// The name of the database file.
  ///
  /// Must be implemented by subclasses.
  String get databaseName;

  /// The version of the database.
  ///
  /// Must be implemented by subclasses.
  int get databaseVersion;

  /// Gets the database path.
  Future<String> get _databasePath async {
    final dir = await getApplicationDocumentsDirectory();
    final path = join(dir.parent.path, 'databases');
    return join(
      path,
      databaseName.endsWith('.db') ? databaseName : '$databaseName.db',
    );
  }

  /// Gets the database instance asynchronously.
  ///
  /// If using isolated execution, this initializes the executor.
  /// Otherwise, it returns the direct database instance.
  Future<Database?> get __database async {
    if (_inIsolate) {
      await _initIsolatedExecutor();

      // Returning null since database operations will go through the executor
      // in case of isolated execution
      return null;
    }

    _database ??= await _initDatabase();
    return _database;
  }

  /// Initializes the isolated executor if not already initialized.
  ///
  Future<void> _initIsolatedExecutor() async {
    if (_isolateExecutor != null) return;

    final dbPath = await _databasePath;
    _isolateExecutor = Sqlite3IsolateDatabaseExecutor(
      dbPath,
      debugLogging: debugLogging,
    );

    // Initialize the database in the isolate
    await _isolateExecutor!.run<void>((db) async {
      // Handling configuration and migration of database
      await _initializeDatabaseSchemaInIsolate(db);
    });
  }

  /// Initializes the database (used only in non-isolated mode).
  ///
  Future<Database> _initDatabase({
    String? vfs,
    OpenMode mode = OpenMode.readWriteCreate,
    bool uri = false,
    bool? mutex,
  }) async {
    final dbPath = await _databasePath;

    final db = sqlite3.open(
      dbPath,
      vfs: vfs,
      mode: mode,
      uri: uri,
      mutex: mutex,
    );

    // Handling configuration and migration of database
    await _initializeDatabaseSchemaInIsolate(db);

    return db;
  }

  /// Handles the database configuration and migration related stuffs
  ///
  /// This method is responsible for all the callbacks like onCreate, onUpgrade,
  /// onDowngrade, etc.
  ///
  Future<void> _initializeDatabaseSchemaInIsolate(Database db) async {
    // Configure the database
    await onConfigure(db, databaseVersion);

    // Getting the current version of the database
    final currentVersion = _getCurrentVersion(db);

    // If current version is null
    if (currentVersion == null) {
      await onCreate(db, databaseVersion);
    }
    // If current version is less than database version
    else if (currentVersion < databaseVersion) {
      await onUpgrade(db, currentVersion, databaseVersion);
    }
    // If current version is greater than database version
    else if (currentVersion > databaseVersion) {
      await onDowngrade(db, databaseVersion, currentVersion);
    }

    // Delete the all versions and insert the current version
    // in the schema_version table
    if (currentVersion != databaseVersion) {
      db.execute('DELETE FROM schema_version;');
      db.execute(
        'INSERT INTO schema_version (version) VALUES (?)',
        [databaseVersion],
      );
    }
  }

  /// Retrieves the current version of the database schema.
  ///
  /// This method ensures that the `schema_version` table exists, which is used to
  /// track the current version of the database. If the table does not exist, it
  /// will be created with a single `version` column. Then, the method attempts
  /// to read the version from the table.
  ///
  /// Returns the current schema version as an [int], or `null` if:
  /// - The table is empty,
  /// - An error occurs while executing the query.
  int? _getCurrentVersion(Database db) {
    try {
      // Ensure the schema_version table exists
      db.execute(
        '''
      CREATE TABLE IF NOT EXISTS schema_version (
        version INTEGER NOT NULL
      )
      ''',
      );

      // Query the current version from the schema_version table
      final result = db.select('SELECT version FROM schema_version');

      // Return the version if it exists, otherwise null
      return result.isNotEmpty ? result.first['version'] as int : null;
    } catch (e) {
      return null;
    }
  }

  /// Executes a database operation, using isolation if enabled.
  ///
  /// This is the key method that provides a unified interface for both
  /// direct and isolated database operations.
  Future<T> execute<T>(Future<T> Function(Database db) operation) async {
    if (_inIsolate) {
      await _initIsolatedExecutor();
      return await _isolateExecutor!.run(operation);
    } else {
      final db = await __database;
      if (db == null) {
        throw StateError('Database is not initialized');
      }
      return await operation(db);
    }
  }

  /// Abstract method to be implemented by subclasses for database configuration.
  /// This function will be invoked on the very beginning of the database creation
  /// You can run script to configure the database.
  /// Like:
  /// - db.execute('PRAGMA journal_mode=WAL;');
  /// - db.execute('PRAGMA synchronous=NORMAL;');
  /// - db.execute('PRAGMA cache_size=-20000;');
  ///
  Future<void> onConfigure(Database db, int version);

  /// Abstract method to be implemented by subclasses for database creation.
  ///
  /// This method should create all necessary tables for the specific database.
  Future<void> onCreate(Database db, int version);

  /// Handles database upgrades through migration scripts.
  ///
  /// Can be overridden by subclasses if needed.
  Future<void> onUpgrade(Database db, int oldVersion, int newVersion) async {
    for (int i = oldVersion + 1; i <= newVersion; i++) {
      await runMigrationScript(db, i);
    }
  }

  /// Handles database downgrades through migration scripts.
  ///
  /// Can be overridden by subclasses if needed.
  /// Runs downgrade scripts in reverse order, from [oldVersion] down to [newVersion + 1].
  Future<void> onDowngrade(Database db, int oldVersion, int newVersion) async {
    for (int i = oldVersion; i > newVersion; i--) {
      await runMigrationScript(db, i);
    }
  }

  /// Runs the migration script for the given version.
  ///
  /// Should be implemented by subclasses to handle specific migrations.
  Future<void> runMigrationScript(Database db, int version);

  /// Delete all the tables in the database.
  ///
  /// This method should be implemented by subclasses to handle clearing
  /// their specific tables.
  ///
  Future<void> deleteTables();

  /// Closes the database connection.
  ///
  /// This should be called when the database is no longer needed.
  Future<void> close() async {
    if (_database != null) {
      _database!.dispose();
      _database = null;
    }

    _isolateExecutor = null;
  }
}
