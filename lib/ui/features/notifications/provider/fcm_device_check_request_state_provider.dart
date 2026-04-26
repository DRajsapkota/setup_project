import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/provider/logged_in_user_id_provider.dart';
import '../models/fcm_device_check_response.dart';
import '../repository/notification_repository.dart';
import '../states/fcm_device_check_request_state.dart';
import 'notification_repository_provider.dart';

final fcmDeviceCheckRequestStateProvider = NotifierProvider<
    FcmDeviceCheckRequestStateNotifier,
    FcmDeviceCheckRequestState>(FcmDeviceCheckRequestStateNotifier.new);

/// FcmDeviceCheckRequestStateNotifier
///
class FcmDeviceCheckRequestStateNotifier
    extends Notifier<FcmDeviceCheckRequestState> {
  /// Notification Repository
  ///
  late final NotificationRepository _repository =
      ref.read(notificationRepositoryProvider);

  @override
  FcmDeviceCheckRequestState build() => FcmDeviceCheckRequestState();

  /// Method to check if device is already registered or not
  ///
  Future<void> checkIfDeviceIsAlreadyRegisteredOrNot({
    bool forceRefresh = true,
    CancelToken? cancelToken,
    void Function(FcmDeviceCheckResponse? response)? onCompleted,
  }) async {
    // Update state
    if (ref.mounted) {
      state = FcmDeviceCheckRequestState(
        requesting: true,
      );
    }

    // Getting response from the network or cache
    final response = await _repository.checkIfDeviceAlreadyRegistered(
      userId: ref.refresh(loggedInUserIdProvider),
      forceRefresh: forceRefresh,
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
      },
      (r) async {
        if (ref.mounted) {
          state = state.copy(
            requesting: false,
            error: '',
            response: r,
          );
        }

        // Trigger on completed callback
        onCompleted?.call(r);
      },
    );
  }
}
