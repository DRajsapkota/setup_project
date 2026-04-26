import '../enums/login_request_type.dart';
import '../models/login_response.dart';

class LoginRequestState {
  final LoginRequestType? type;
  final bool requesting;
  final String? error;
  final LoginResponse? response;

  LoginRequestState({
    this.type,
    this.requesting = false,
    this.error,
    this.response,
  });

  /// Method to copy
  LoginRequestState copy({
    LoginRequestType? type,
    bool? requesting,
    String? error,
    LoginResponse? response,
  }) {
    return LoginRequestState(
      type: type ?? this.type,
      requesting: requesting ?? this.requesting,
      error: error != null
          ? error.isEmpty
              ? null
              : error
          : this.error,
      response: response ?? this.response,
    );
  }
}
