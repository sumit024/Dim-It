/// State reported by the Android foreground service / native prefs.
class NativeDimmerSnapshot {
  const NativeDimmerSnapshot({
    required this.enabled,
    required this.intensity,
    required this.running,
  });

  final bool enabled;
  final int intensity;
  final bool running;
}
