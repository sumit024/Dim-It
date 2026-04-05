import '../entities/dimmer_settings.dart';

abstract class DimmerPreferencesRepository {
  Future<DimmerSettings> load();

  Future<void> save(DimmerSettings settings);
}
