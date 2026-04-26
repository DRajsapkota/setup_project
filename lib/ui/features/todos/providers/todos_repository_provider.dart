import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/sqlite3/todos_repository.dart';
import '../repositories/sqlite3/todos_repository_impl.dart';

final todosRepositoryProvider = Provider<TodosRepository>((ref) {
  return TodosRepositoryImpl();
});
