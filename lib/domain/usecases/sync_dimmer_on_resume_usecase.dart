import '../entities/dimmer_settings.dart';
import '../repositories/dimmer_preferences_repository.dart';
import '../repositories/screen_overlay_repository.dart';
import '../services/platform_capabilities.dart';

/// Reconciles overlay permission and service when the app returns to foreground.
class SyncDimmerOnResumeUseCase {
  SyncDimmerOnResumeUseCase({
    required DimmerPreferencesRepository preferences,
    required ScreenOverlayRepository overlay,
    required PlatformCapabilities platform,
  })  : _preferences = preferences,
        _overlay = overlay,
        _platform = platform;

  final DimmerPreferencesRepository _preferences;
  final ScreenOverlayRepository _overlay;
  final PlatformCapabilities _platform;

  Future<DimmerSettings> call(DimmerSettings current) async {
    if (!_platform.supportsSystemOverlay) return current;

    final granted = await _overlay.isOverlayPermissionGranted();
    if (!granted && current.enabled) {
      try {
        await _overlay.stopDimmer();
      } on Object {
        // ignore
      }
      final next = current.copyWith(enabled: false);
      await _preferences.save(next);
      return next;
    }

    if (granted && current.enabled) {
      try {
        await _overlay.startDimmer(current.intensity);
      } on Object {
        // ignore
      }
    }

    return current;
  }
}
