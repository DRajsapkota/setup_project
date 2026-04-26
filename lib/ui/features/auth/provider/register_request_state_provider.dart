import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../models/register_response.dart';
import '../repository/auth_repository.dart';
import '../states/register_request_state.dart';
import 'auth_repository_provider.dart';

final registerRequestStateProvider =
    NotifierProvider<RegisterRequestStateNotifier, RegisterRequestState>(
  RegisterRequestStateNotifier.new,
);

/// RegisterRequestStateNotifier
///
class RegisterRequestStateNotifier extends Notifier<RegisterRequestState> {
  /// Auth Repository
  ///
  late final AuthRepository _repository = ref.read(authRepositoryProvider);

  /// Completer for confirming request is not send multiple times
  ///
  Completer<void>? _requestCompleter;

  @override
  RegisterRequestState build() => RegisterRequestState();

  /// Method to handle register
  ///
  Future<void> register({
    required Map<String, dynamic> payloads,
    Map<String, dynamic>? medias,
    CancelToken? cancelToken,
    void Function(RegisterResponse?)? onCompleted,
  }) async {
    if (_requestCompleter != null && !_requestCompleter!.isCompleted) {
      onCompleted?.call(null);
      return;
    }

    // Initialize completer
    _requestCompleter = Completer();

    // Update state
    if (ref.mounted) {
      state = RegisterRequestState(
        requesting: true,
        payloads: state.payloads,
        files: state.files,
      );
    }

    // Getting response from the network or cache
    final response = await _repository.register(
      payloads: payloads,
      medias: medias,
      cancelToken: cancelToken,
    );

    // After getting response
    response.fold(
      (l) {
        if (ref.mounted) {
          state = state.copy(
            requesting: false,
            error: l.message,
          );
        }

        // Trigger on completed callback
        onCompleted?.call(null);

        // Showing toast message in case of error
        if (l.message != null) Fluttertoast.showToast(msg: l.message!);

        // Complete the completer
        _requestCompleter?.complete();
      },
      (r) async {
        if (ref.mounted) {
          state = state.copy(
            requesting: false,
            error: '',
            response: r,
            payloads: {},
            files: {},
          );
        }

        // Trigger on completed callback
        onCompleted?.call(r);

        // Complete the completer
        _requestCompleter?.complete();
      },
    );
  }
}
