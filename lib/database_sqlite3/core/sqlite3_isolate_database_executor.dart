import 'dart:async';
import 'dart:isolate';
import 'package:flutter/services.dart';
import 'package:sqlite3/sqlite3.dart';
import '../../utils/logger.dart';

/// A class that executes SQLite database operations in a separate isolate
/// to avoid UI thread blocking and ensure thread safety.
///
class Sqlite3IsolateDatabaseExecutor {
  final String _dbPath;
  final bool _debugLogging;
  final String _journalMode;
  final String _synchronous;
  final String _cacheSize;

  /// Creates an executor for running database operations in an isolate
  ///
  /// [dbPath] - Path to the SQLite database file
  /// [debugLogging] - Whether to enable verbose logging for debugging
  /// [journalMode] - The journal mode to use for the database
  ///                 Default is 'WAL'
  /// [synchronous] - The synchronous mode to use for the database
  ///                 Default is 'NORMAL'
  /// [cacheSize] - The cache size to use for the database
  ///                 Default is '-8000'
  ///                 '-' represent the size in kilobytes
  ///
  ///
  Sqlite3IsolateDatabaseExecutor(
    this._dbPath, {
    bool debugLogging = false,
    String journalMode = 'WAL',
    String synchronous = 'NORMAL',
    String cacheSize = '-8000',
  })  : _debugLogging = debugLogging,
        _journalMode = journalMode,
        _synchronous = synchronous,
        _cacheSize = cacheSize;

  /// Executes a database task in an isolated thread and returns the result
  ///
  /// [task] - The database operation to execute
  /// [T] - The return type of the operation
  ///
  Future<T> run<T>(Future<T> Function(Database db) task) async {
    if (_debugLogging) {
      Logger.logMessage('Starting database operation in isolate');
    }

    final receivePort = ReceivePort();
    final completer = Completer<T>();

    // Error listener for the receive port
    receivePort.listen(
      (dynamic message) {
        if (message is T) {
          completer.complete(message);
        } else if (message is _IsolateError) {
          completer.completeError(message.error, message.stackTrace);
        } else {
          completer.completeError(
            StateError('Unexpected message type: ${message.runtimeType}'),
          );
        }
      },
      onError: completer.completeError,
      cancelOnError: true,
    );

    try {
      await Isolate.spawn<_IsolateDbMessage<T>>(
        _isolateEntry,
        _IsolateDbMessage<T>(
          receivePort.sendPort,
          _dbPath,
          task,
          debugLogging: _debugLogging,
          isolateToken: RootIsolateToken.instance,
          journalMode: _journalMode,
          synchronous: _synchronous,
          cacheSize: _cacheSize,
        ),
        errorsAreFatal: true,
        debugName:
            'SQLite3Isolate_${_dbPath.split('/').lastOrNull?.split('.').firstOrNull ?? ''}',
      );

      return await completer.future;
    } catch (e, st) {
      receivePort.close();
      Logger.logError('Failed to spawn isolate: $e\n$st');
      rethrow;
    } finally {
      receivePort.close();
    }
  }

  /// Entry point for the isolate where database operations are executed.
  ///
  /// This static method is invoked when a new isolate is spawned. It opens
  /// the database, executes the provided [task], and sends the result or
  /// any error back to the main isolate via the [SendPort].
  ///
  /// [message] - An [_IsolateDbMessage] containing the necessary information
  ///             for executing the database task.
  ///
  static Future<void> _isolateEntry<T>(_IsolateDbMessage<T> message) async {
    if (message.debugLogging) {
      Logger.logMessage(
        'Isolate started for database at ${message.dbPath.split('/').lastOrNull?.split('.').firstOrNull ?? ''}',
      );
    }

    if (message.isolateToken != null) {
      BackgroundIsolateBinaryMessenger.ensureInitialized(
        message.isolateToken!,
      );
    }

    final db = sqlite3.open(message.dbPath);

    // Optimize SQLite settings for memory
    db.execute('PRAGMA journal_mode=${message.journalMode};');
    db.execute('PRAGMA synchronous=${message.synchronous};');
    db.execute('PRAGMA cache_size=${message.cacheSize};');

    // Execute the database task
    try {
      int startAt = DateTime.now().microsecondsSinceEpoch;

      if (message.debugLogging) {
        Logger.logMessage(
          'Executing database task in isolate (${DateTime.fromMicrosecondsSinceEpoch(startAt).toIso8601String().split('.').first})',
        );
      }

      final result = await message.task(db);

      if (message.debugLogging) {
        final endAt = DateTime.now().microsecondsSinceEpoch;
        Logger.logMessage(
          'Database task completed successfully (${DateTime.fromMicrosecondsSinceEpoch(endAt).toIso8601String().split('.').first})',
        );
        Logger.logMessage(
          'Time taken: ${(endAt - startAt) ~/ 1000} milliseconds',
        );
      }

      message.sendPort.send(result);
    } catch (e, st) {
      if (message.debugLogging) {
        Logger.logError('Database task failed: $e\n$st');
      }

      message.sendPort.send(_IsolateError(e, st));
    } finally {
      if (message.debugLogging) {
        Logger.logMessage('Closing database connection in isolate');
      }

      db.dispose();
    }
  }
}

/// A container class for isolate communication messages
///
class _IsolateDbMessage<T> {
  final SendPort sendPort;
  final String dbPath;
  final Future<T> Function(Database db) task;
  final bool debugLogging;
  final RootIsolateToken? isolateToken;
  final String journalMode;
  final String synchronous;
  final String cacheSize;

  _IsolateDbMessage(
    this.sendPort,
    this.dbPath,
    this.task, {
    this.debugLogging = false,
    this.isolateToken,
    this.journalMode = 'WAL',
    this.synchronous = 'NORMAL',
    this.cacheSize = '-8000',
  });
}

/// A wrapper class for sending errors through isolates
///
class _IsolateError {
  final dynamic error;
  final StackTrace stackTrace;

  _IsolateError(this.error, this.stackTrace);
}
