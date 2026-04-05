/// User-facing dimmer configuration persisted in the app.
class DimmerSettings {
  const DimmerSettings({
    required this.enabled,
    required this.intensity,
  });

  final bool enabled;

  /// 0–100 dim strength (black overlay alpha).
  final int intensity;

  DimmerSettings copyWith({
    bool? enabled,
    int? intensity,
  }) {
    return DimmerSettings(
      enabled: enabled ?? this.enabled,
      intensity: intensity ?? this.intensity,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is DimmerSettings &&
        other.enabled == enabled &&
        other.intensity == intensity;
  }

  @override
  int get hashCode => Object.hash(enabled, intensity);
}
