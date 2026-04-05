import '../entities/dimmer_settings.dart';
import '../repositories/dimmer_preferences_repository.dart';
import '../repositories/screen_overlay_repository.dart';
import '../services/platform_capabilities.dart';

class UpdateDimmerIntensityUseCase {
  UpdateDimmerIntensityUseCase({
    required DimmerPreferencesRepository preferences,
    required ScreenOverlayRepository overlay,
    required PlatformCapabilities platform,
  })  : _preferences = preferences,
        _overlay = overlay,
        _platform = platform;

  final DimmerPreferencesRepository _preferences;
  final ScreenOverlayRepository _overlay;
  final PlatformCapabilities _platform;

  Future<void> call({
    required int intensity,
    required bool dimmerEnabled,
    required DimmerSettings previous,
  }) async {
    final clamped = intensity.clamp(0, 100);
    await _preferences.save(previous.copyWith(intensity: clamped));

    if (_platform.supportsSystemOverlay && dimmerEnabled) {
      try {
        await _overlay.setIntensity(clamped);
      } on Object {
        // ignore
      }
    }
  }
}
