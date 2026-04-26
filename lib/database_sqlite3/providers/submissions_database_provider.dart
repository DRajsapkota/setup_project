import 'package:sqlite3/sqlite3.dart';

import '../../utils/logger.dart';
import '../core/base_sqlite3_database_provider.dart';
import '../tables/submissions/submissions_table.dart';

class SubmissionsSqlite3DatabaseProvider extends BaseSqlite3DatabaseProvider {
  SubmissionsSqlite3DatabaseProvider._()
      : super(
          inIsolate: true,
          debugLogging: true,
        );

  static final SubmissionsSqlite3DatabaseProvider instance =
      SubmissionsSqlite3DatabaseProvider._();

  @override
  String get databaseName => 'submissions_zite.db';

  @override
  int get databaseVersion => 1;

  @override
  Future<void> onConfigure(Database db, int version) async {
    db.execute('PRAGMA journal_mode=WAL;');
    db.execute('PRAGMA synchronous=NORMAL;');
    db.execute('PRAGMA cache_size=-20000;');
  }

  @override
  Future<void> onCreate(Database db, int version) async {
    await SubmissionsTable.instance.createTable(db);
  }

  @override
  Future<void> runMigrationScript(Database db, int version) async {
    await SubmissionsTable.instance.migrateTable(db, version);
  }

  @override
  Future<void> deleteTables() async {
    try {
      await SubmissionsTable.instance.deleteTable();
    } catch (e) {
      Logger.logError(e);
    }
  }
}
