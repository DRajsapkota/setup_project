import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../../../../core/services/storage/storage_keys.dart';
import '../../../../core/services/storage/storage_service_provider.dart';
import '../models/login_response.dart';
import '../repository/auth_repository.dart';
import '../states/login_request_state.dart';
import '../enums/login_request_type.dart';
import 'auth_repository_provider.dart';

final loginRequestStateProvider =
    NotifierProvider<LoginRequestStateNotifier, LoginRequestState>(
  LoginRequestStateNotifier.new,
);

/// LoginRequestStateNotifier
///
class LoginRequestStateNotifier extends Notifier<LoginRequestState> {
  /// Auth Repository
  ///
  late final AuthRepository _repository = ref.read(authRepositoryProvider);

  /// Completer for confirming request is not send multiple times
  ///
  Completer<void>? _requestCompleter;

  @override
  LoginRequestState build() => LoginRequestState();

  /// Method to handle login
  ///
  Future<void> login({
    Map<String, dynamic> payloads = const {},
    void Function(bool success)? onCompleted,
    LoginRequestType type = LoginRequestType.password,
    CancelToken? cancelToken,
  }) async {
    if (_requestCompleter != null && !_requestCompleter!.isCompleted) {
      onCompleted?.call(false);
      return;
    }

    // Initialize completer
    _requestCompleter = Completer();

    // Update state
    if (ref.mounted) {
      state = LoginRequestState(
        requesting: true,
        type: type,
      );
    }

    // If type is google sign in
    // Handle separately
    if (type == LoginRequestType.google) {
      await _handleGoogleSignIn(
        onCompleted: onCompleted,
        cancelToken: cancelToken,
      );
      return;
    }

    // Else if type is apple sign in or password
    final response = type == LoginRequestType.password
        ? await _repository.login(
            payloads: payloads,
            cancelToken: cancelToken,
          )
        : await _repository.appleLogin(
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

        // Store user data to local storage
        await _storeUserData(r);

        // Trigger on completed callback
        onCompleted?.call(true);

        // Complete the completer
        _requestCompleter?.complete();
      },
    );
  }

  /// Method to handle google sign in separately
  ///
  Future<void> _handleGoogleSignIn({
    List<String> scopes = const ["email"],
    void Function(bool success)? onCompleted,
    CancelToken? cancelToken,
  }) async {
    await _repository.googleLogin(
      cancelToken: cancelToken,
      scopes: scopes,
      onCompleted: (response) {
        if (!ref.mounted) return;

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

            // Store user data to local storage
            await _storeUserData(r);

            // Trigger on completed callback
            onCompleted?.call(true);

            // Complete the completer
            _requestCompleter?.complete();
          },
        );
      },
    );
  }

  /// Method to store user data to the hive
  ///
  Future<void> _storeUserData(LoginResponse response) async {
    if (ref.mounted) {
      final storageService = ref.read(storageServiceProvider);

      if (response.access != null) {
        await storageService.set(
          StorageKeys.loggedInUserToken,
          response.access,
        );

        await storageService.set(
          StorageKeys.loggedInUserRefreshToken,
          response.refresh,
        );

        await storageService.set(
          StorageKeys.loggedInUserId,
          response.userId,
        );

        await storageService.set(
          StorageKeys.loggedInUserEmail,
          response.email,
        );

        await storageService.set(
          StorageKeys.loggedInUserUsername,
          response.username,
        );

        await storageService.set(
          StorageKeys.tokenRefreshedDate,
          DateTime.now().toIso8601String(),
        );
      }
    }
  }
}
