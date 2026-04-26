import 'package:dio/dio.dart';
import 'package:flutter_project_starter_template/core/services/network/typedefs/response_or_exception.dart';
import 'package:flutter_project_starter_template/ui/features/auth/models/forget_password_response.dart';
import 'package:flutter_project_starter_template/ui/features/auth/models/login_response.dart';
import 'package:flutter_project_starter_template/ui/features/auth/models/register_response.dart';

abstract class AuthRepository {
  ///  Base endpoint path for login
  ///
  String get path4Login;

  ///  Base endpoint path for google login
  ///
  String get path4GoogleLogin;

  ///  Base endpoint path for apple login
  ///
  String get path4AppleLogin;

  ///  Base endpoint path for register
  ///
  String get path4Register;

  ///  Base endpoint path for forget password
  ///
  String get path4ForgetPassword;

  /// Method to login
  ///
  Future<EitherResponseOrException<LoginResponse>> login({
    required Map<String, dynamic> payloads,
    CancelToken? cancelToken,
  });

  /// Method to handle register
  ///
  Future<EitherResponseOrException<RegisterResponse>> register({
    required Map<String, dynamic> payloads,
    Map<String, dynamic>? medias,
    CancelToken? cancelToken,
  });

  /// Method to handle forgot password
  ///
  Future<EitherResponseOrException<ForgotPasswordResponse>> forgetPassword({
    required Map<String, dynamic> payloads,
    CancelToken? cancelToken,
  });

  /// Method to handle google login
  ///
  Future<void> googleLogin({
    List<String> scopes = const ["email"],
    void Function(EitherResponseOrException<LoginResponse>)? onCompleted,
    CancelToken? cancelToken,
  });

  /// Method to handle apple login
  ///
  Future<EitherResponseOrException<LoginResponse>> appleLogin({
    CancelToken? cancelToken,
  });
}
