import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../repository/auth_repository.dart';
import '../states/forgot_password_request_state.dart';
import 'auth_repository_provider.dart';

final forgotPasswordRequestStateProvider = NotifierProvider<
    ForgotPasswordRequestStateNotifier, ForgotPasswordRequestState>(
  ForgotPasswordRequestStateNotifier.new,
);

/// ForgotPasswordRequestStateNotifier
///
class ForgotPasswordRequestStateNotifier
    extends Notifier<ForgotPasswordRequestState> {
  /// Auth Repository
  ///
  late final AuthRepository _repository = ref.read(authRepositoryProvider);

  /// Completer for confirming request is not send multiple times
  ///
  Completer<void>? _requestCompleter;

  @override
  ForgotPasswordRequestState build() => ForgotPasswordRequestState();

  /// Method to handle forgot password
  ///
  Future<void> forgotPassword({
    required Map<String, dynamic> payloads,
    CancelToken? cancelToken,
    void Function(bool success)? onCompleted,
  }) async {
    if (_requestCompleter != null && !_requestCompleter!.isCompleted) {
      onCompleted?.call(false);
      return;
    }

    // Initialize the completer
    _requestCompleter?.complete();

    // Update state
    if (ref.mounted) {
      state = ForgotPasswordRequestState(
        requesting: true,
      );
    }

    // Getting response from the network or cache
    final response = await _repository.forgetPassword(
      payloads: payloads,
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
        onCompleted?.call(false);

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
          );
        }

        // Showing toast message in case of error
        if (r.message != null) Fluttertoast.showToast(msg: r.message!);

        // Trigger on completed callback
        onCompleted?.call(true);

        // Complete the completer
        _requestCompleter?.complete();
      },
    );
  }
}
