import 'package:flutter/foundation.dart';

import '../../domain/entities/dimmer_settings.dart';
import '../../domain/repositories/dimmer_preferences_repository.dart';
import '../../domain/services/platform_capabilities.dart';
import '../../domain/usecases/bootstrap_dimmer_usecase.dart';
import '../../domain/usecases/open_battery_settings_usecase.dart';
import '../../domain/usecases/set_dimmer_enabled_usecase.dart';
import '../../domain/usecases/sync_dimmer_on_resume_usecase.dart';
import '../../domain/usecases/update_dimmer_intensity_usecase.dart';

/// Presentation logic for the dimmer home screen; depends only on domain types.
class DimmerViewModel extends ChangeNotifier {
  DimmerViewModel({
    required DimmerPreferencesRepository preferencesRepository,
    required PlatformCapabilities platform,
    required BootstrapDimmerUseCase bootstrap,
    required SyncDimmerOnResumeUseCase syncOnResume,
    required SetDimmerEnabledUseCase setEnabled,
    required UpdateDimmerIntensityUseCase updateIntensity,
    required OpenBatterySettingsUseCase openBattery,
  })  : _preferencesRepository = preferencesRepository,
        _platform = platform,
        _bootstrap = bootstrap,
        _syncOnResume = syncOnResume,
        _setEnabled = setEnabled,
        _updateIntensity = updateIntensity,
        _openBattery = openBattery;

  final DimmerPreferencesRepository _preferencesRepository;
  final PlatformCapabilities _platform;
  final BootstrapDimmerUseCase _bootstrap;
  final SyncDimmerOnResumeUseCase _syncOnResume;
  final SetDimmerEnabledUseCase _setEnabled;
  final UpdateDimmerIntensityUseCase _updateIntensity;
  final OpenBatterySettingsUseCase _openBattery;

  DimmerSettings _settings = const DimmerSettings(
    enabled: false,
    intensity: 30,
  );
  bool _loading = true;

  bool get loading => _loading;

  bool get supportsSystemOverlay => _platform.supportsSystemOverlay;

  bool get enabled => _settings.enabled;

  double get intensity => _settings.intensity.toDouble();

  Future<void> bootstrap() async {
    final next = await _bootstrap.call();
    final stored = await _preferencesRepository.load();
    if (next != stored) {
      await _preferencesRepository.save(next);
    }
    _settings = next;
    _loading = false;
    notifyListeners();
  }

  Future<void> onAppResumed() async {
    _settings = await _syncOnResume.call(_settings);
    notifyListeners();
  }

  /// Returns a platform error message when starting the overlay fails.
  Future<String?> setDimmerEnabled(bool value) async {
    final err = await _setEnabled(
      enabled: value,
      intensity: _settings.intensity,
      previous: _settings,
    );
    _settings = await _preferencesRepository.load();
    notifyListeners();
    return err;
  }

  Future<void> setIntensity(double value) async {
    await _updateIntensity(
      intensity: value.round(),
      dimmerEnabled: _settings.enabled,
      previous: _settings,
    );
    _settings = await _preferencesRepository.load();
    notifyListeners();
  }

  /// `true` when the OS intent failed and a manual settings hint should be shown.
  Future<bool> openBatterySettings() => _openBattery.call();
}
