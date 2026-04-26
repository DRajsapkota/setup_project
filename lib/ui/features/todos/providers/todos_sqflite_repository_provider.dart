import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/sqflite/todos_repository.dart';
import '../repositories/sqflite/todos_repository_impl.dart';

final todosSqfliteRepositoryProvider = Provider<TodosRepository>((ref) {
  return TodosRepositoryImpl();
});
