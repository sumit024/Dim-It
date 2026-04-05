import '../repositories/screen_overlay_repository.dart';
import '../services/platform_capabilities.dart';

class OpenBatterySettingsUseCase {
  OpenBatterySettingsUseCase({
    required ScreenOverlayRepository overlay,
    required PlatformCapabilities platform,
  })  : _overlay = overlay,
        _platform = platform;

  final ScreenOverlayRepository _overlay;
  final PlatformCapabilities _platform;

  /// Returns `true` if the settings intent could not be opened (show fallback hint).
  Future<bool> call() async {
    if (!_platform.supportsSystemOverlay) return false;
    try {
      await _overlay.openBatteryOptimizationSettings();
      return false;
    } on Object {
      return true;
    }
  }
}
