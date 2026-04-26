import 'package:flutter_project_starter_template/database/tables/submissions/submission_schema.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../utils/logger.dart';
import '../../core/base_database_provider.dart';
import '../../core/base_table.dart';
import '../../providers/submissions_database_provider.dart';

class SubmissionsTable extends BaseTable<SubmissionSchema> {
  @override
  BaseDatabaseProvider get provider =>
      SubmissionsSqfliteDatabaseProvider.instance;

  @override
  String get tableName => "tbl_submissions";

  @override
  String get column4OrderBy => columnCaseSummary;

  @override
  List<String> get columns4Query => [columnInstanceId, columnSubmissionData];

  @override
  String get sortingOrder => "DESC";

  @override
  SubmissionSchema fromJson(json) => SubmissionSchema.fromJson(json);

  /// Columns
  static const String columnId = "id";
  static const String columnInstanceId = "instance_id";
  static const String columnSubmissionData = "submission_data";
  static const String columnHistory = "case_history";
  static const String columnCaseSummary = "case_summary";
  static const String columnTags = "tags";

  /// Private static instance, initialized lazily.
  ///
  static SubmissionsTable? _instance;

  /// Private Constructor
  ///
  SubmissionsTable._internal();

  /// Lazy-loaded singleton instance of this class
  ///
  static SubmissionsTable get instance {
    if (_instance == null) {
      Logger.logMessage("SubmissionsTable is initialized!");
    }
    _instance ??= SubmissionsTable._internal();
    return _instance!;
  }

  @override
  Future<void> createTable(Database database) async {
    database.execute(
      "CREATE TABLE IF NOT EXISTS $tableName ("
      "$columnId INTEGER PRIMARY KEY AUTOINCREMENT,"
      "$columnInstanceId TEXT,"
      "$columnSubmissionData TEXT,"
      "$columnHistory TEXT,"
      "$columnCaseSummary TEXT,"
      "$columnTags TEXT"
      ")",
    );
  }

  @override
  Future<void> migrateTable(Database db, int version) async {
    switch (version) {
      case 2:
        break;
      default:
        break;
    }
  }
}
