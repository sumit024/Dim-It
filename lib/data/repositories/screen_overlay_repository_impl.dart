import 'package:flutter/services.dart';

import '../../domain/entities/native_dimmer_snapshot.dart';
import '../../domain/repositories/screen_overlay_repository.dart';
import '../datasources/dim_overlay_platform_channel.dart';

class ScreenOverlayRepositoryImpl implements ScreenOverlayRepository {
  ScreenOverlayRepositoryImpl(this._channel);

  final DimOverlayPlatformChannel _channel;

  @override
  Future<bool> isOverlayPermissionGranted() =>
      _channel.isOverlayPermissionGranted();

  @override
  Future<void> openOverlaySettings() => _channel.openOverlaySettings();

  @override
  Future<void> startDimmer(int intensity) async {
    try {
      await _channel.startDimmer(intensity: intensity);
    } on PlatformException catch (e) {
      throw Exception(e.message ?? 'Could not start dimmer');
    }
  }

  @override
  Future<void> stopDimmer() => _channel.stopDimmer();

  @override
  Future<void> setIntensity(int intensity) => _channel.setIntensity(intensity);

  @override
  Future<NativeDimmerSnapshot?> getNativeSnapshot() async {
    final s = await _channel.getState();
    if (s == null) return null;
    return NativeDimmerSnapshot(
      enabled: s.enabled,
      intensity: s.intensity,
      running: s.running,
    );
  }

  @override
  Future<void> openBatteryOptimizationSettings() =>
      _channel.openBatteryOptimizationSettings();
}
