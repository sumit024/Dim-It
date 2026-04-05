import '../entities/native_dimmer_snapshot.dart';

abstract class ScreenOverlayRepository {
  Future<bool> isOverlayPermissionGranted();

  Future<void> openOverlaySettings();

  Future<void> startDimmer(int intensity);

  Future<void> stopDimmer();

  Future<void> setIntensity(int intensity);

  Future<NativeDimmerSnapshot?> getNativeSnapshot();

  Future<void> openBatteryOptimizationSettings();
}
