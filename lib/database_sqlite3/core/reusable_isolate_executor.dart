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

  /// Isolate management
  Isolate? _isolate;
  SendPort? _isolateSendPort;
  ReceivePort? _isolateReceivePort;
  Completer<void>? _isolateInitializationCompleter;
  bool _isIsolateInitialized = false;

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
    if (!_isIsolateInitialized) return _initializeIsolate<T>(task);

    try {
      await _isolateInitializationCompleter?.future;

      final completer = Completer<T>();

      // Listener for the receive port
      _isolateReceivePort?.listen(
        (dynamic message) {
          if (message is _IsolateError) {
            completer.completeError(message.error, message.stackTrace);
          } else if (message is T) {
            completer.complete(message);
          } else {
            completer.completeError(
              StateError('Unexpected message type: ${message.runtimeType}'),
            );
          }
        },
        onError: completer.completeError,
        cancelOnError: true,
      );

      _isolateSendPort?.send(
        _IsolateDbOperationMessage<T>(_isolateReceivePort!.sendPort, task),
      );

      return await completer.future;
    } catch (e, st) {
      _isolateReceivePort?.close();
      _isolateReceivePort = null;
      _isIsolateInitialized = false;
      _isolateInitializationCompleter = null;
      if (_debugLogging) Logger.logError('Failed to send message: $e\n$st');
      rethrow;
    } finally {
      _isolateReceivePort?.close();
      _isolateReceivePort = null;
    }
  }

  /// Method to initialize isolate
  ///
  Future<T> _initializeIsolate<T>(Future<T> Function(Database db) task) async {
    _isIsolateInitialized = true;
    _isolateInitializationCompleter = Completer<void>();
    _isolateReceivePort = ReceivePort();
    final completer = Completer<T>();

    // Listener for the receive port
    _isolateReceivePort?.listen(
      (dynamic message) {
        if (message is _IsolateInitializeResponseMessage) {
          Logger.logMessage("Isolate Initialized");
          _isolateSendPort = message.sendPort;
          message.sendPort.send(
            _IsolateDbOperationMessage<T>(
              _isolateReceivePort!.sendPort,
              task,
            ),
          );
          _isolateInitializationCompleter?.complete();
        } else if (message is T) {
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
      _isolate = await Isolate.spawn<_IsolateInitializeMessage<T>>(
        _isolateEntry,
        _IsolateInitializeMessage<T>(
          _isolateReceivePort!.sendPort,
          _dbPath,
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
      _isolateReceivePort?.close();
      _isolateReceivePort = null;
      _isIsolateInitialized = false;
      _isolateInitializationCompleter = null;
      if (_debugLogging) Logger.logError('Failed to spawn isolate: $e\n$st');
      rethrow;
    } finally {
      _isolateReceivePort?.close();
      _isolateReceivePort = null;
    }
  }

  /// Entry point for the isolate where database operations are executed.
  ///
  /// This static method is invoked when a new isolate is spawned. It opens
  /// the database, executes the provided [task], and sends the result or
  /// any error back to the main isolate via the [SendPort].
  ///
  /// [message] - An [_IsolateDbOperationMessage] containing the necessary information
  ///             for executing the database task.
  ///
  static Future<void> _isolateEntry<T>(
    _IsolateInitializeMessage<T> message,
  ) async {
    // Insuring BackgroundIsolateBinaryMessenger is initialized
    if (message.isolateToken != null) {
      BackgroundIsolateBinaryMessenger.ensureInitialized(message.isolateToken!);
    }

    // Logging the initialization
    if (message.debugLogging) {
      Logger.logMessage(
        '[Isolate Started] ${message.dbPath.split('/').lastOrNull?.split('.').firstOrNull ?? ''}',
      );
    }

    // Creating receiver port for communication
    final receiver = ReceivePort();

    // Opening the database
    final db = sqlite3.open(message.dbPath);

    // Optimize SQLite settings for memory
    db.execute('PRAGMA journal_mode=${message.journalMode};');
    db.execute('PRAGMA synchronous=${message.synchronous};');
    db.execute('PRAGMA cache_size=${message.cacheSize};');

    // Sending the send port to the main isolate
    message.sendPort.send(_IsolateInitializeResponseMessage(receiver.sendPort));

    // Executed Tasks
    final tasks = <int, Completer<void>>{};

    // Inner method to execute the database task
    Future<void> execute<V>(
      int id,
      Future<V?> Function(Database db) task,
      SendPort sendPort,
    ) async {
      // If tasks is not empty and pending
      if (tasks.isNotEmpty) {
        for (final completer in tasks.values) {
          await completer.future;
        }
      }

      // Add task to the task completer
      tasks[id] = Completer<void>();

      // Execute the database task
      try {
        int startAt = DateTime.now().microsecondsSinceEpoch;

        if (message.debugLogging) {
          Logger.logMessage(
            'Executing database task in isolate (${DateTime.fromMicrosecondsSinceEpoch(startAt).toIso8601String().split('.').first})',
          );
        }

        final result = await task(db);

        if (message.debugLogging) {
          final endAt = DateTime.now().microsecondsSinceEpoch;
          Logger.logMessage(
            'Database task completed successfully (${DateTime.fromMicrosecondsSinceEpoch(endAt).toIso8601String().split('.').first})',
          );
          Logger.logMessage(
            'Time taken: ${(endAt - startAt) ~/ 1000} milliseconds',
          );
        }

        tasks[id]?.complete();
        sendPort.send(result);
      } catch (e, st) {
        if (message.debugLogging) {
          Logger.logError('Database task failed: $e\n$st');
        }

        tasks[id]?.complete();
        sendPort.send(_IsolateError(e, st));
      }
    }

    // Listener for the receive port
    receiver.listen(
      (msg) {
        if (msg is _IsolateDbOperationMessage) {
          final id = DateTime.now().microsecondsSinceEpoch;
          execute(id, msg.task, msg.sendPort);
        } else if (msg is _IsolateShutdownMessage) {
          db.dispose();
          receiver.close();
          if (message.debugLogging) {
            Logger.logMessage('Database closed in isolate');
          }
          Isolate.exit();
        }
      },
      onError: (e, st) {
        db.dispose();
        if (message.debugLogging) {
          Logger.logError('Error in isolate receiver: $e');
        }
        message.sendPort.send(_IsolateError(e, st));
      },
      cancelOnError: true,
    );
  }

  Future<void> close() async {
    if (_isolate != null && _isolateSendPort != null) {
      _isolateSendPort?.send(_IsolateShutdownMessage());
      await Future.delayed(
          Duration(milliseconds: 100)); // Allow shutdown to process
      _isolate?.kill();
      _isolate = null;
    }
    _isIsolateInitialized = false;
    _isolateReceivePort?.close();
    _isolateReceivePort = null;
    _isolateSendPort = null;
    _isolateInitializationCompleter = null;
  }
}

/// A container class for isolate initializer messages
///
class _IsolateInitializeMessage<T> {
  final SendPort sendPort;
  final String dbPath;

  // Database Configuration option
  final String journalMode;
  final String synchronous;
  final String cacheSize;

  // Isolate Token
  final RootIsolateToken? isolateToken;

  // Logging option
  final bool debugLogging;

  _IsolateInitializeMessage(
    this.sendPort,
    this.dbPath, {
    this.journalMode = 'WAL',
    this.synchronous = 'NORMAL',
    this.cacheSize = '-8000',
    this.isolateToken,
    this.debugLogging = false,
  });
}

/// A container class for isolate initializer messages
///
class _IsolateInitializeResponseMessage {
  final SendPort sendPort;

  _IsolateInitializeResponseMessage(this.sendPort);
}

/// A container class for isolate communication messages
///
class _IsolateDbOperationMessage<T> {
  final SendPort sendPort;
  final Future<T> Function(Database db) task;

  _IsolateDbOperationMessage(
    this.sendPort,
    this.task,
  );
}

/// A wrapper class for sending errors through isolates
///
class _IsolateError {
  final dynamic error;
  final StackTrace stackTrace;

  _IsolateError(this.error, this.stackTrace);
}

/// Isolate shutdown message
///
class _IsolateShutdownMessage {}
