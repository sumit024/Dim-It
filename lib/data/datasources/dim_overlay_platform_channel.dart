import 'package:flutter/services.dart';

/// Low-level Android MethodChannel for the native dim overlay service.
class DimOverlayPlatformChannel {
  DimOverlayPlatformChannel();

  static const MethodChannel _channel =
      MethodChannel('com.dimit.app.dim_it/dim_overlay');

  Future<bool> isOverlayPermissionGranted() async {
    final v = await _channel.invokeMethod<bool>('isOverlayPermissionGranted');
    return v ?? false;
  }

  Future<void> openOverlaySettings() async {
    await _channel.invokeMethod<void>('openOverlaySettings');
  }

  Future<void> startDimmer({required int intensity}) async {
    await _channel.invokeMethod<void>('startDimmer', {
      'intensity': intensity.clamp(0, 100),
    });
  }

  Future<void> stopDimmer() async {
    await _channel.invokeMethod<void>('stopDimmer');
  }

  Future<void> setIntensity(int intensity) async {
    await _channel.invokeMethod<void>('setIntensity', {
      'intensity': intensity.clamp(0, 100),
    });
  }

  Future<DimOverlayChannelState?> getState() async {
    final map = await _channel.invokeMethod<Map<dynamic, dynamic>>('getState');
    if (map == null) return null;
    return DimOverlayChannelState(
      enabled: map['enabled'] as bool? ?? false,
      intensity: (map['intensity'] as num?)?.toInt() ?? 30,
      running: map['running'] as bool? ?? false,
    );
  }

  Future<void> openBatteryOptimizationSettings() async {
    await _channel.invokeMethod<void>('openBatteryOptimizationSettings');
  }
}

class DimOverlayChannelState {
  const DimOverlayChannelState({
    required this.enabled,
    required this.intensity,
    required this.running,
  });

  final bool enabled;
  final int intensity;
  final bool running;
}
