import 'dart:async';
import 'dart:isolate';
import 'sql_query_builder.dart';
import 'package:sqlite3/sqlite3.dart';
import '../../../utils/logger.dart';
import 'base_sqlite3_database_provider.dart';
import 'base_schema.dart';

/// An abstract class representing a table for a generic entity type [T].
///
/// This class serves as a base for creating various tables for different
/// entities. It defines the common operations that any table should
/// implement, such as creating the table, inserting, updating, deleting,
/// and querying records.
///
/// The type parameter [T] represents the entity class.
abstract class BaseTable<T extends BaseSchema> {
  /// The database provider.
  ///
  /// This provider is responsible for connecting to the database.
  BaseSqlite3DatabaseProvider get provider;

  /// The name of the table.
  ///
  /// Each derived class should specify the table name for the entity.
  String get tableName;

  /// The list of columns for querying in
  ///
  /// The query given in fetch [fetch] function will execute on this columns
  List<String> get columns4Query;

  /// The column for order by
  ///
  /// Fetched items will be ordered by this column
  String get column4OrderBy;

  /// Specifies the sorting direction for the result set.
  ///
  /// Determines how the data in the column referenced by [column4OrderBy]
  /// should be ordered when fetched.
  ///
  /// It is only applicable for [fetch] function. And [fetchWithRawQuery] if orderBy
  /// is not provided.
  ///
  /// Valid values are:
  /// - `'ASC'` for ascending order (e.g., A → Z, 0 → 9)
  /// - `'DESC'` for descending order (e.g., Z → A, 9 → 0)
  ///
  /// Default value is `'ASC'`
  ///
  /// This value directly affects the ordering of the retrieved items.
  String get sortingOrder => 'ASC';

  /// Method to get Schema [T] from json data
  ///
  /// This will lead to convert json data to the schema [T]
  T fromJson(dynamic json);

  /// Creates the table in the database.
  ///
  /// This method should be called during the database initialization to
  /// create the table structure in the database.
  Future<void> createTable(Database database);

  /// Migrate the table in the database.
  ///
  /// This method should be called during the database initialization to
  /// create the table structure in the database.
  Future<void> migrateTable(Database db, int version);

  /// Inserts a new record into the table.
  ///
  /// [schema] is the instance of [T] to be inserted.
  /// Returns inserted [T] if the insert was successful, otherwise `null`.
  Future<T?> insert(T schema) async {
    return provider.execute<T?>((database) async {
      try {
        database.execute(
          'INSERT OR IGNORE INTO $tableName (${schema.toJson().keys.join(', ')}) VALUES (${schema.toJson().values.map((_) => '?').join(', ')})',
          schema.toJson().values.toList(),
        );

        final result = database
            .select('SELECT * FROM $tableName ORDER BY id DESC LIMIT 1');

        if (result.isEmpty) return null;

        final id = result.first['id'] as int;

        return schema.copy(id: id) as T;
      } catch (e) {
        Logger.logError(e);
        return null;
      }
    });
  }

  /// Inserts list of new records into the table with batch if necessary.
  ///
  /// [schemas] is the list of instance of [T] to be inserted.
  /// Returns inserted `true` if the insert was successful, otherwise `false`.
  Future<bool> inserts(
    List<T> schemas, {
    bool batch = false,
  }) async {
    return provider.execute<bool>((database) async {
      try {
        // If schema is empty return false
        if (schemas.isEmpty) return false;

        // Getting the json from the first schema
        final firstJson = schemas.first.toJson();

        // Extracting the columns from the first schema
        final columns = firstJson.keys.toList();

        // Creating the placeholders for the insert statement
        final placeholders = List.filled(columns.length, '?').join(', ');

        // Creating the sql insert statement
        final sql =
            'INSERT OR IGNORE INTO $tableName (${columns.join(', ')}) VALUES ($placeholders)';

        // Creating the insert statement
        final statement = database.prepare(sql);

        // If batch is enabled, use dynamic batching
        if (batch) {
          // Calculating the total records and dynamic batch size
          final total = schemas.length;
          final batchSize = (total / 50).ceil().clamp(50, 5000);

          Logger.logMessage('Total: $total, Batch Size: $batchSize');

          // Executing the insert statement in batches
          for (int i = 0; i < total; i += batchSize) {
            final upper = (i + batchSize).clamp(0, total);
            final chunk = schemas.sublist(i, upper);

            database.execute('BEGIN TRANSACTION');

            for (final schema in chunk) {
              final json = schema.toJson();
              final values = columns.map((key) => json[key] ?? '').toList();
              statement.execute(values);
            }

            database.execute('COMMIT');
          }
        } else {
          // Executing the insert statement
          for (final schema in schemas) {
            final json = schema.toJson();

            // Ensure nulls fields are set to blank
            final values = json.values.map((v) => v ?? '').toList();

            // Executing the statement
            statement.execute(values);
          }
        }

        // Disposing the statement
        statement.dispose();

        return true;
      } catch (e) {
        Logger.logError(e);
        return false;
      }
    });
  }

  /// Updates an existing record in the table.
  ///
  /// [id] is the identifier of the record to be updated.
  /// [schema] is the instance of [T] with updated data.
  /// Returns updated [T] if the update was successful, otherwise `null`.
  Future<T?> update(int id, T schema) async {
    return provider.execute<T?>((database) async {
      try {
        // Get the record from the database
        final result = database
            .select('SELECT * FROM $tableName WHERE id = ? LIMIT 1', [id]);

        // If record not found return null
        if (result.isEmpty) return null;

        // Convert the schema to a map
        final schemaJson = Map<String, dynamic>.from(schema.toJson());

        // Remove nulls and 'id' (we don't update primary key)
        schemaJson.removeWhere((key, value) => value == null || key == 'id');

        // If schema is empty return null
        if (schemaJson.isEmpty) return null;

        // Creating the set clause as per the json schema
        final setClause = schemaJson.keys.map((key) => '$key = ?').join(', ');

        // Creating the values list
        final values = schemaJson.values.toList();

        // Adding id at the end for WHERE clause
        values.add(id);

        // Executing the update
        database.execute(
          'UPDATE $tableName SET $setClause WHERE id = ?',
          values,
        );

        // Getting the updated row
        final updated = database.select(
          'SELECT * FROM $tableName WHERE id = ? LIMIT 1',
          [id],
        );

        // If updated row is empty return null
        if (updated.isEmpty) return null;

        return fromJson(updated.first);
      } catch (e) {
        Logger.logError(e);
        return null;
      }
    });
  }

  /// Deletes a record from the table.
  ///
  /// [id] is the identifier of the record to be deleted.
  /// Returns `true` if the deletion was successful, otherwise `false`.
  Future<bool> delete(int id) async {
    return provider.execute<bool>((database) async {
      try {
        // Delete the record
        database.execute(
          'DELETE FROM $tableName WHERE id = ?',
          [id],
        );

        // Check how many rows were affected
        final changes = database.updatedRows;

        return changes > 0;
      } catch (e) {
        Logger.logError(e);
        return false;
      }
    });
  }

  /// Deletes all records from the table.
  ///
  /// Returns `true` if the deletion was successful, otherwise `false`.
  Future<bool> deleteAll() async {
    return provider.execute<bool>((database) async {
      try {
        // Delete all the records
        database.execute('DELETE FROM $tableName');

        // Check how many rows were affected
        final changes = database.updatedRows;

        return changes > 0;
      } catch (e) {
        Logger.logError(e);
        return false;
      }
    });
  }

  /// Retrieves a record from the table by its identifier.
  ///
  /// [id] is the identifier of the record to be retrieved.
  /// Returns an instance of [T] if the record was found, otherwise `null`.
  Future<T?> get(int id) async {
    return provider.execute<T?>((database) async {
      try {
        // Get the record from the database
        final result = database
            .select('SELECT * FROM $tableName WHERE id = ? LIMIT 1', [id]);

        // If record not found return null
        if (result.isEmpty) return null;

        return fromJson(result.first);
      } catch (e) {
        Logger.logError(e);
      }

      return null;
    });
  }

  /// Fetches all records from the table.
  ///
  /// [limit] specifies the maximum number of records to fetch.
  /// [offset] specifies the starting point for the query.
  /// [query] is an optional search query to filter records.
  /// Returns a list of [T] instances.
  Future<List<T>> fetch({
    int page = 1,
    int limit = 50,
    String? query,
  }) async {
    return provider.execute<List<T>>((database) async {
      try {
        // Creating the where clause
        final whereClause = query != null
            ? query.isNotEmpty
                ? columns4Query
                    .map((column) => 'LOWER($column) LIKE ?')
                    .join(' OR ')
                : null
            : null;

        // Creating the where args
        final whereArgs = query != null && query.isNotEmpty
            ? [
                '%$query%',
                '%$query%',
                '%$query%',
              ]
            : null;

        // Creating the final Query
        final sql = whereClause != null
            ? 'SELECT * FROM $tableName WHERE $whereClause ORDER BY $column4OrderBy $sortingOrder LIMIT ? OFFSET ?'
            : 'SELECT * FROM $tableName ORDER BY $column4OrderBy $sortingOrder LIMIT ? OFFSET ?';

        // Executing the query
        final result = database.select(
          sql,
          [...?whereArgs, limit, (page - 1) * limit],
        );

        // If result is empty return empty list
        if (result.isEmpty) return List.empty();

        // Converting the result to list of [T]
        final lst = Isolate.run(
          () => result.map((json) => fromJson(json)).toList(growable: true),
        );

        return lst;
      } catch (e) {
        Logger.logError(e);
      }
      return List.empty();
    });
  }

  /// Fetches records from the table with a custom SQL query.
  ///
  /// This method allows for advanced querying using SQL statements.
  /// It supports pagination, filtering, grouping, and sorting.
  ///
  /// [limit] specifies the maximum number of records to fetch.
  /// [page] specifies the page number for pagination. The default value is 1.
  /// [where] is the optional WHERE clause to apply filters.
  /// [whereArgs] contains the values that replace the ? placeholders in the WHERE clause.
  /// [groupBy] specifies the optional GROUP BY clause to group the results.
  /// [orderBy] specifies the optional ORDER BY clause to sort the results.
  ///
  /// Returns a list of [T] instances that match the query.
  Future<List<T>> fetchWithRawQuery({
    int page = 1,
    int limit = 50,
    String? where,
    List<Object?>? whereArgs,
    List<String>? columns,
    String? groupBy,
    String? orderBy,
  }) async {
    return provider.execute<List<T>>((database) async {
      try {
        // Creating the final sql query
        final sql = SqlQueryBuilder()
            .table(tableName)
            .columns(columns ?? [])
            .where(where, args: whereArgs)
            .groupBy(groupBy)
            .orderBy(orderBy ?? '$column4OrderBy $sortingOrder')
            .limit(limit)
            .offset((page - 1) * limit)
            .build();

        // Executing the query
        final result = database.select(
          sql,
          [...?whereArgs],
        );

        // If result is empty return empty list
        if (result.isEmpty) return List.empty();

        // Converting the result to list of [T]
        final lst = Isolate.run(
          () => result.map((json) => fromJson(json)).toList(growable: true),
        );

        return lst;
      } catch (e) {
        Logger.logError(e);
      }
      return List.empty();
    });
  }

  /// Executes a raw SQL query and maps the results to a list of [T] instances.
  ///
  /// This method provides a flexible way to interact with the database using custom SQL queries.
  /// It leverages the [SqlQueryBuilder] to construct the query and handle parameters.
  ///
  /// The [builder] parameter is an instance of [SqlQueryBuilder] that encapsulates the queryDetails:
  /// - `build()`: Generates the SQL query string.
  /// - `whereArgs`: Provides the values for any placeholders in the query.
  ///
  /// The method executes the query using the underlying database connection and maps the resulting
  /// rows to a list of [T] objects using the `fromJson` method.
  ///
  /// **Returns:**
  /// A [Future] that resolves to a list of [T] instances representing the query results.
  /// If an error occurs during the query execution, an empty list is returned.
  ///
  Future<List<T>> rawQuery({
    required SqlQueryBuilder builder,
  }) async {
    return provider.execute<List<T>>((database) async {
      try {
        // If builder contains different table name or null update this with current
        // table name
        if (builder.tableName != tableName) {
          builder.table(tableName);
        }

        // Creating the final sql query
        final sql = builder.build();

        // Executing the query
        final result = database.select(
          sql,
          [...?builder.whereArgs],
        );

        // If result is empty return empty list
        if (result.isEmpty) return List.empty();

        // Converting the result to list of [T]
        final lst = Isolate.run(
          () => result.map((json) => fromJson(json)).toList(growable: true),
        );

        return lst;
      } catch (e) {
        Logger.logError(e);
      }
      return List.empty();
    });
  }

  /// Retrieves the total number of records in the table.
  ///
  /// Returns the total count of records.
  Future<int> count() async {
    return provider.execute<int>((database) async {
      try {
        // Creating the final sql query
        final sql = 'SELECT COUNT(*) AS count FROM $tableName';

        // Executing the query
        final res = database.select(sql);

        // If result is empty return 0
        if (res.isEmpty) return 0;

        // Returning the count
        return (res.first['count'] as int?) ?? 0;
      } catch (e) {
        Logger.logError(e);
      }
      return 0;
    });
  }

  /// Delete the table.
  ///
  Future<void> deleteTable() async {
    return provider.execute<void>((database) async {
      try {
        database.execute("DROP TABLE IF EXISTS $tableName");
      } catch (e) {
        Logger.logError(e);
      }
    });
  }
}
