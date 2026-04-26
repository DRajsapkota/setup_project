import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../enums/onboarding_item.dart';

final activeOnboardingItemProvider =
    NotifierProvider<ActiveOnboardingItemNotifier, OnboardingItem>(
        ActiveOnboardingItemNotifier.new);

/// ActiveOnboardingItemNotifier
///
class ActiveOnboardingItemNotifier extends Notifier<OnboardingItem> {
  @override
  OnboardingItem build() => OnboardingItem.item1;

  /// Method to get the user profile
  ///
  void onActiveItemChanged(OnboardingItem item) {
    if (item != state) {
      state = item;
    }
  }
}
