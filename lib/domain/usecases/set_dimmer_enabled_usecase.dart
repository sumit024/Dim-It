import '../entities/dimmer_settings.dart';
import '../repositories/dimmer_preferences_repository.dart';
import '../repositories/screen_overlay_repository.dart';
import '../services/notification_permission_port.dart';
import '../services/platform_capabilities.dart';

/// Turns system dimming on or off and persists state.
class SetDimmerEnabledUseCase {
  SetDimmerEnabledUseCase({
    required DimmerPreferencesRepository preferences,
    required ScreenOverlayRepository overlay,
    required PlatformCapabilities platform,
    required NotificationPermissionPort notificationPermission,
  })  : _preferences = preferences,
        _overlay = overlay,
        _platform = platform,
        _notificationPermission = notificationPermission;

  final DimmerPreferencesRepository _preferences;
  final ScreenOverlayRepository _overlay;
  final PlatformCapabilities _platform;
  final NotificationPermissionPort _notificationPermission;

  /// Returns an error message for UI when start fails; `null` on success.
  Future<String?> call({
    required bool enabled,
    required int intensity,
    required DimmerSettings previous,
  }) async {
    final clamped = intensity.clamp(0, 100);

    if (!_platform.supportsSystemOverlay) {
      await _preferences.save(
        previous.copyWith(enabled: enabled, intensity: clamped),
      );
      return null;
    }

    if (!enabled) {
      try {
        await _overlay.stopDimmer();
      } on Object {
        // ignore
      }
      await _preferences.save(previous.copyWith(enabled: false));
      return null;
    }

    await _notificationPermission.ensureRequestedIfNeeded();

    if (!await _overlay.isOverlayPermissionGranted()) {
      await _overlay.openOverlaySettings();
      await _preferences.save(previous.copyWith(enabled: false));
      return null;
    }

    try {
      await _overlay.startDimmer(clamped);
    } on Exception catch (e) {
      await _preferences.save(previous.copyWith(enabled: false));
      final m = e.toString();
      return m.startsWith('Exception: ')
          ? m.substring('Exception: '.length)
          : m;
    } on Object catch (e) {
      await _preferences.save(previous.copyWith(enabled: false));
      return e.toString();
    }

    await _preferences.save(
      previous.copyWith(enabled: true, intensity: clamped),
    );
    return null;
  }
}
