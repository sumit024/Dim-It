import '../../domain/entities/dimmer_settings.dart';
import '../../domain/repositories/dimmer_preferences_repository.dart';
import '../datasources/dimmer_preferences_local_data_source.dart';

class DimmerPreferencesRepositoryImpl implements DimmerPreferencesRepository {
  DimmerPreferencesRepositoryImpl(this._local);

  final DimmerPreferencesLocalDataSource _local;

  @override
  Future<DimmerSettings> load() => _local.load();

  @override
  Future<void> save(DimmerSettings settings) => _local.save(settings);
}
