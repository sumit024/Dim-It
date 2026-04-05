import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/dimmer_settings.dart';

class DimmerPreferencesLocalDataSource {
  DimmerPreferencesLocalDataSource({SharedPreferences? preferences})
      : _preferencesFuture = preferences != null
            ? Future.value(preferences)
            : SharedPreferences.getInstance();

  static const _kEnabled = 'dim_enabled';
  static const _kIntensity = 'dim_intensity';

  final Future<SharedPreferences> _preferencesFuture;

  Future<DimmerSettings> load() async {
    final p = await _preferencesFuture;
    return DimmerSettings(
      enabled: p.getBool(_kEnabled) ?? false,
      intensity: p.getInt(_kIntensity) ?? 30,
    );
  }

  Future<void> save(DimmerSettings settings) async {
    final p = await _preferencesFuture;
    await p.setBool(_kEnabled, settings.enabled);
    await p.setInt(_kIntensity, settings.intensity);
  }
}
