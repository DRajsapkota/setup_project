import 'dart:isolate';

import 'package:flutter/material.dart';
import 'package:flutter_project_starter_template/core/styles/naxa_app_theme.dart';
import 'package:flutter_project_starter_template/database_sqlite3/tables/submissions/submissions_table.dart';
import 'package:flutter_project_starter_template/database/tables/submissions/submissions_table.dart' as sqf;
import 'package:flutter_project_starter_template/database_sqlite3/tables/todos/todos_table.dart';
import 'package:flutter_project_starter_template/ui/common/info_dialog.dart';
import 'package:flutter_project_starter_template/ui/common/progress_dialog.dart';
import 'package:flutter_project_starter_template/ui/features/todos/models/sumission_data.dart';
import 'package:flutter_project_starter_template/utils/extension_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/services/router/app_router.dart';
import '../../../../../utils/logger.dart';
import '../../models/todo.dart';
import '../../providers/todos_repository_provider.dart';
import '../../providers/todos_sqflite_repository_provider.dart';
import '../widgets/todo_item_view.dart';

enum _DatabasePlugin { sqflite, sqlite3 }

class _TimeStats {
  final int totalInserted;
  final int totalInsertedTime;
  final int totalFetched;
  final int totalFetchedTime;
  final int totalCount;
  final int totalCountFetchedTime;

  _TimeStats({
    this.totalInserted = 0,
    this.totalInsertedTime = 0,
    this.totalFetched = 0,
    this.totalFetchedTime = 0,
    this.totalCount = 0,
    this.totalCountFetchedTime = 0,
  });

  _TimeStats copy({
    int? totalInserted,
    int? totalInsertedTime,
    int? totalFetched,
    int? totalFetchedTime,
    int? totalCount,
    int? totalCountFetchedTime,
  }) {
    return _TimeStats(
      totalInserted: totalInserted ?? this.totalInserted,
      totalInsertedTime: totalInsertedTime ?? this.totalInsertedTime,
      totalFetched: totalFetched ?? this.totalFetched,
      totalFetchedTime: totalFetchedTime ?? this.totalFetchedTime,
      totalCount: totalCount ?? this.totalCount,
      totalCountFetchedTime:
          totalCountFetchedTime ?? this.totalCountFetchedTime,
    );
  }

  @override
  String toString() {
    return """
      Total Inserted: $totalInserted
      Total Inserted Time: $totalInsertedTime
      Total Fetched: $totalFetched
      Total Fetched Time: $totalFetchedTime
      Total Count: $totalCount
      Total Count Time: $totalCountFetchedTime
    """;
  }
}

class TodosScreen extends ConsumerStatefulWidget {
  const TodosScreen({super.key});

  /// Method to navigate to this screen
  ///
  static Future<T?> navigate<T>(BuildContext context) async {
    return context.pushNamed(AppRouter.todos.toPathName);
  }

  @override
  ConsumerState<TodosScreen> createState() => _TodosScreenState();
}

class _TodosScreenState extends ConsumerState<TodosScreen> {
  final _controller = ScrollController();

  final _dbPlugin = ValueNotifier<_DatabasePlugin>(_DatabasePlugin.sqlite3);

  final _todos = ValueNotifier<List<Todo>>(List.empty());
  final _total = ValueNotifier<int>(0);

  /// Time trackers
  ///
  final _stats = ValueNotifier<_TimeStats>(_TimeStats());

  /// Method to insert the todos
  ///
  Future<void> _insertTodos([int n = 1]) async {
    if (n <= 0) return;

    ProgressDialog.show(context);

    final count = await _fetchCount();

    final stopwatch = Stopwatch()..start();

    if (n == 1) {
      final todo = Todo(
        title: 'Title ${count + 1}',
        description: 'Description ${count + 1}',
        isCompleted: count % 2 == 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      if (_dbPlugin.value == _DatabasePlugin.sqlite3) {
        await ref.read(todosRepositoryProvider).insert(todo: todo);
      } else {
        await ref.read(todosSqfliteRepositoryProvider).insert(todo: todo);
      }
      Logger.logMessage('Inserted');

      stopwatch.stop();
      _stats.value = _stats.value.copy(
        totalInserted: n,
        totalInsertedTime: stopwatch.elapsed.inMilliseconds,
      );

      await _fetchTodos(n);
      if (mounted) ProgressDialog.hide(context);
      return;
    }

    final todos = await Isolate.run(
      () => List.generate(
        n,
        (index) => Todo(
          title: 'Title ${count + index + 1}',
          description: 'Description ${count + index + 1}',
          isCompleted: index % 2 == 0,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      ),
    );

    if (_dbPlugin.value == _DatabasePlugin.sqlite3) {
      await ref
          .read(todosRepositoryProvider)
          .inserts(todos: todos, batch: true);
    } else {
      await ref
          .read(todosSqfliteRepositoryProvider)
          .inserts(todos: todos, batch: true);
    }

    stopwatch.stop();
    _stats.value = _stats.value.copy(
      totalInserted: n,
      totalInsertedTime: stopwatch.elapsed.inMilliseconds,
    );

    await _fetchTodos(n);
    if (mounted) ProgressDialog.hide(context);
  }

  /// Method to fetch the todos
  ///
  Future<void> _fetchTodos([int n = 1000]) async {
    final stopwatch = Stopwatch()..start();
    final limit = n > 500 ? 500 : n;

    final todos = _dbPlugin.value == _DatabasePlugin.sqlite3
        ? await ref.read(todosRepositoryProvider).list(
              page: 1,
              limit: limit,
            )
        : await ref.read(todosSqfliteRepositoryProvider).list(
              page: 1,
              limit: limit,
            );

    _todos.value = todos;
    stopwatch.stop();
    _stats.value = _stats.value.copy(
      totalFetched: limit,
      totalFetchedTime: stopwatch.elapsed.inMilliseconds,
    );
    await _fetchCount();
  }

  /// Method to fetch the todos
  ///
  Future<int> _fetchCount() async {
    final stopwatch = Stopwatch()..start();

    final count = _dbPlugin.value == _DatabasePlugin.sqlite3
        ? await ref.read(todosRepositoryProvider).count()
        : await ref.read(todosSqfliteRepositoryProvider).count();

    _total.value = count;
    stopwatch.stop();
    _stats.value = _stats.value.copy(
      totalCount: count,
      totalCountFetchedTime: stopwatch.elapsed.inMilliseconds,
    );
    return count;
  }

  /// Method to insert data with raw sql
  ///
  Future<void> _insertWithRaw([int n = 5000000]) async {
    ProgressDialog.show(context);
    final stopwatch = Stopwatch()..start();
    final count = await TodosTable.instance.provider.execute((db) async {
      // Insert 5 million records
      final stmt = db.prepare(
        'INSERT INTO ${TodosTable.instance.tableName} (${TodosTable.columnTitle}, ${TodosTable.columnDescription}, ${TodosTable.columnIsCompleted}, ${TodosTable.columnCreatedAt}, ${TodosTable.columnUpdatedAt}) VALUES (?, ?, ?, ?, ?)',
      );
      const batchSize = 10000;
      for (var i = 0; i < n; i += batchSize) {
        db.execute('BEGIN TRANSACTION');
        for (var j = 0; j < batchSize && i + j < 5000000; j++) {
          stmt.execute([
            'title - ${i + j}',
            'This is a description for title - ${i + j}',
            (i + j) % 2 == 0 ? 1 : 0,
            DateTime.now().toIso8601String(),
            DateTime.now().toIso8601String(),
          ]);
        }
        db.execute('COMMIT');
      }
      stmt.dispose();

      // Executing the query for count
      final res = db.select(
          'SELECT COUNT(*) AS count FROM ${TodosTable.instance.tableName}');

      // If result is empty return 0
      if (res.isEmpty) return 0;

      // Returning the count
      return (res.first['count'] as int?) ?? 0;
    });

    stopwatch.stop();
    _stats.value = _stats.value.copy(
      totalInserted: n,
      totalInsertedTime: stopwatch.elapsed.inMilliseconds,
      totalCount: count,
    );
    _total.value = count;
    if (mounted) ProgressDialog.hide(context);
  }

  /// Method to toggle the database plugin
  ///
  void _toggleDatabasePlugin() {
    final plugin = _dbPlugin.value;
    _dbPlugin.value = plugin == _DatabasePlugin.sqflite
        ? _DatabasePlugin.sqlite3
        : _DatabasePlugin.sqflite;
    _fetchCount();
  }

  /// Method to insert data with raw sql
  ///
  Future<void> _insertSubmissions() async {
    ProgressDialog.show(context);


    final json = dummySubmissions;

    if (_dbPlugin.value == _DatabasePlugin.sqlite3) {
      final schema = TaskSubmissionHistory.fromJson(json.first).toSchema;
      final schemas = await Isolate.run(
            () => List.generate(50000, (i) => schema),
      );
      final stopwatch = Stopwatch()..start();
      await SubmissionsTable.instance.inserts(schemas);

      stopwatch.stop();
      _stats.value = _stats.value.copy(
        totalInserted: schemas.length,
        totalInsertedTime: stopwatch.elapsed.inMilliseconds,
        totalCount: schemas.length,
      );
      _total.value = schemas.length;
    } else {
      final schema = TaskSubmissionHistory.fromJson(json.first).toSchemaSqf;
      final schemas = await Isolate.run(
            () => List.generate(5000, (i) => schema),
      );

      final stopwatch = Stopwatch()..start();
      await sqf.SubmissionsTable.instance.inserts(schemas);

      stopwatch.stop();
      _stats.value = _stats.value.copy(
        totalInserted: schemas.length,
        totalInsertedTime: stopwatch.elapsed.inMilliseconds,
        totalCount: schemas.length,
      );
      _total.value = schemas.length;
    }

    if (mounted) ProgressDialog.hide(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: ValueListenableBuilder(
          valueListenable: _total,
          builder: (_, total, child) {
            return Text('Todos ($total)');
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4.0,
              children: [
                RotatedBox(
                  quarterTurns: 3,
                  child: Text(
                    _DatabasePlugin.sqflite.name,
                    style: context.textTheme.semibold10,
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: _dbPlugin,
                  builder: (_, plugin, child) {
                    return Switch(
                      value: plugin == _DatabasePlugin.sqlite3,
                      thumbColor: WidgetStatePropertyAll(
                          context.theme.colorScheme.onPrimary),
                      trackColor: WidgetStatePropertyAll(
                          context.theme.colorScheme.primary),
                      trackOutlineColor: WidgetStatePropertyAll(
                          context.theme.colorScheme.primary),
                      activeTrackColor: context.theme.colorScheme.primary,
                      inactiveTrackColor: context.theme.colorScheme.primary,
                      inactiveThumbColor: context.theme.colorScheme.onPrimary,
                      onChanged: (v) {
                        _toggleDatabasePlugin();
                      },
                    );
                  },
                ),
                RotatedBox(
                  quarterTurns: 1,
                  child: Text(
                    _DatabasePlugin.sqlite3.name,
                    style: context.textTheme.semibold10,
                  ),
                ),
              ],
            ),
          )
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        spacing: 8.0,
        children: [
          FloatingActionButton.extended(
            heroTag: 'addOne',
            onPressed: () async {
              _insertTodos().then(
                (v) {
                  if (context.mounted) {
                    InfoDialog.show(context,
                        info: _stats.value.toString(), buttonText: 'Ok');
                  }
                },
              );
            },
            label: Text("Add One"),
          ),
          FloatingActionButton.extended(
            heroTag: 'add5000',
            onPressed: () async {
              _insertTodos(5000).then(
                (v) {
                  if (context.mounted) {
                    InfoDialog.show(context,
                        info: _stats.value.toString(), buttonText: 'Ok');
                  }
                },
              );
            },
            label: Text("Add 5000"),
          ),
          FloatingActionButton.extended(
            heroTag: 'add50000',
            onPressed: () async {
              _insertTodos(50000).then(
                (v) {
                  if (context.mounted) {
                    InfoDialog.show(context,
                        info: _stats.value.toString(), buttonText: 'Ok');
                  }
                },
              );
            },
            label: Text("Add 50000"),
          ),
          FloatingActionButton.extended(
            heroTag: 'add500000',
            onPressed: () async {
              _insertTodos(500000).then((v) {
                if (context.mounted) {
                  InfoDialog.show(context,
                      info: _stats.value.toString(), buttonText: 'Ok');
                }
              }, onError: (e) {
                if (context.mounted) ProgressDialog.hide(context);
              });
            },
            label: Text("Add 500000"),
          ),
          FloatingActionButton.extended(
            heroTag: 'add1000000',
            onPressed: () async {
              _insertTodos(1000000).then((v) {
                if (context.mounted) {
                  InfoDialog.show(context,
                      info: _stats.value.toString(), buttonText: 'Ok');
                }
              }, onError: (e) {
                if (context.mounted) ProgressDialog.hide(context);
              });
            },
            label: Text("Add 1000000"),
          ),
          ValueListenableBuilder(
            valueListenable: _dbPlugin,
            builder: (_, plugin, child) {
              return FloatingActionButton.extended(
                heroTag: 'add5000000',
                backgroundColor: plugin == _DatabasePlugin.sqlite3
                    ? null
                    : context.theme.disabledColor,
                elevation: plugin == _DatabasePlugin.sqlite3 ? null : 0.0,
                onPressed: plugin == _DatabasePlugin.sqlite3
                    ? () async {
                        _insertWithRaw(5000000).then((v) {
                          if (context.mounted) {
                            InfoDialog.show(context,
                                info: _stats.value.toString(),
                                buttonText: 'Ok');
                          }
                        }, onError: (e) {
                          if (context.mounted) ProgressDialog.hide(context);
                        });
                      }
                    : null,
                label: Text("Raw 5000000"),
              );
            },
          ),
          FloatingActionButton.extended(
            heroTag: 'Add Submission',
            onPressed: () async {
              _insertSubmissions().then((v) {
                if (context.mounted) {
                  InfoDialog.show(context,
                      info: _stats.value.toString(), buttonText: 'Ok');
                }
              }, onError: (e) {
                if (context.mounted) ProgressDialog.hide(context);
              });
            },
            label: Text("Add Submission"),
          ),
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: _todos,
        builder: (_, list, child) {
          return ListView.separated(
            controller: _controller,
            itemCount: list.length,
            itemBuilder: (context, index) {
              final todo = list[index];
              return TodoItemView(todo: todo);
            },
            separatorBuilder: (_, int i) => SizedBox(height: 12.0),
          );
        },
      ),
    );
  }
}
