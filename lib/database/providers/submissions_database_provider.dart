import 'package:flutter_project_starter_template/database/core/base_database_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../utils/logger.dart';
import '../tables/submissions/submissions_table.dart';

class SubmissionsSqfliteDatabaseProvider extends BaseDatabaseProvider {
  SubmissionsSqfliteDatabaseProvider._();

  static final SubmissionsSqfliteDatabaseProvider instance =
  SubmissionsSqfliteDatabaseProvider._();

  @override
  String get databaseName => 'submissions_zite_sqlite.db';

  @override
  int get databaseVersion => 1;

  @override
  Future<void> onConfigure(Database db) async {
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
