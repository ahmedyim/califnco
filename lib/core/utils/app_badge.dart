import 'package:app_badge_plus/app_badge_plus.dart';

/// Sets the number on the app icon. Launchers that don't support badges ignore it.
Future<void> setAppBadge(int count) async {
  try {
    await AppBadgePlus.updateBadge(count < 0 ? 0 : count);
  } catch (_) {
    // Unsupported launcher: nothing to show.
  }
}
