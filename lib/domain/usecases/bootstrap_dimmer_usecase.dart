import '../entities/dimmer_settings.dart';
import '../repositories/dimmer_preferences_repository.dart';
import '../repositories/screen_overlay_repository.dart';
import '../services/platform_capabilities.dart';

/// Loads persisted + native state and restarts the overlay service when appropriate.
class BootstrapDimmerUseCase {
  BootstrapDimmerUseCase({
    required DimmerPreferencesRepository preferences,
    required ScreenOverlayRepository overlay,
    required PlatformCapabilities platform,
  })  : _preferences = preferences,
        _overlay = overlay,
        _platform = platform;

  final DimmerPreferencesRepository _preferences;
  final ScreenOverlayRepository _overlay;
  final PlatformCapabilities _platform;

  Future<DimmerSettings> call() async {
    var settings = await _preferences.load();

    if (_platform.supportsSystemOverlay) {
      try {
        final native = await _overlay.getNativeSnapshot();
        if (native != null && (native.running || native.enabled)) {
          settings = DimmerSettings(
            enabled: native.enabled || native.running,
            intensity: native.intensity.clamp(0, 100),
          );
        }
      } on Object {
        // MissingPluginException in tests; channel errors on device.
      }

      if (settings.enabled) {
        try {
          if (await _overlay.isOverlayPermissionGranted()) {
            await _overlay.startDimmer(settings.intensity);
          }
        } on Object {
          // ignore
        }
      }
    }

    return settings;
  }
}
