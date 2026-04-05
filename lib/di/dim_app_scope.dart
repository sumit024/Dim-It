import '../data/datasources/dimmer_preferences_local_data_source.dart';
import '../data/datasources/dim_overlay_platform_channel.dart';
import '../data/datasources/notification_permission_data_source.dart';
import '../data/platform/flutter_platform_capabilities.dart';
import '../data/repositories/dimmer_preferences_repository_impl.dart';
import '../data/repositories/screen_overlay_repository_impl.dart';
import '../domain/usecases/bootstrap_dimmer_usecase.dart';
import '../domain/usecases/open_battery_settings_usecase.dart';
import '../domain/usecases/set_dimmer_enabled_usecase.dart';
import '../domain/usecases/sync_dimmer_on_resume_usecase.dart';
import '../domain/usecases/update_dimmer_intensity_usecase.dart';
import '../presentation/view_model/dimmer_view_model.dart';

/// Composition root: wires data sources, repositories, use cases, and UI state.
class DimAppScope {
  DimAppScope._({required this.dimmerViewModel});

  final DimmerViewModel dimmerViewModel;

  factory DimAppScope.create() {
    final platform = FlutterPlatformCapabilities();
    final overlayChannel = DimOverlayPlatformChannel();
    final overlayRepository = ScreenOverlayRepositoryImpl(overlayChannel);

    final prefsDataSource = DimmerPreferencesLocalDataSource();
    final preferencesRepository =
        DimmerPreferencesRepositoryImpl(prefsDataSource);

    final notificationPermission = NotificationPermissionDataSource();

    final bootstrap = BootstrapDimmerUseCase(
      preferences: preferencesRepository,
      overlay: overlayRepository,
      platform: platform,
    );
    final syncOnResume = SyncDimmerOnResumeUseCase(
      preferences: preferencesRepository,
      overlay: overlayRepository,
      platform: platform,
    );
    final setEnabled = SetDimmerEnabledUseCase(
      preferences: preferencesRepository,
      overlay: overlayRepository,
      platform: platform,
      notificationPermission: notificationPermission,
    );
    final updateIntensity = UpdateDimmerIntensityUseCase(
      preferences: preferencesRepository,
      overlay: overlayRepository,
      platform: platform,
    );
    final openBattery = OpenBatterySettingsUseCase(
      overlay: overlayRepository,
      platform: platform,
    );

    final viewModel = DimmerViewModel(
      preferencesRepository: preferencesRepository,
      platform: platform,
      bootstrap: bootstrap,
      syncOnResume: syncOnResume,
      setEnabled: setEnabled,
      updateIntensity: updateIntensity,
      openBattery: openBattery,
    );

    return DimAppScope._(dimmerViewModel: viewModel);
  }

  /// For tests: inject a fixed [SharedPreferences] instance.
  factory DimAppScope.test({
    required DimmerPreferencesLocalDataSource prefsDataSource,
  }) {
    final platform = FlutterPlatformCapabilities();
    final overlayChannel = DimOverlayPlatformChannel();
    final overlayRepository = ScreenOverlayRepositoryImpl(overlayChannel);
    final preferencesRepository =
        DimmerPreferencesRepositoryImpl(prefsDataSource);
    final notificationPermission = NotificationPermissionDataSource();

    final viewModel = DimmerViewModel(
      preferencesRepository: preferencesRepository,
      platform: platform,
      bootstrap: BootstrapDimmerUseCase(
        preferences: preferencesRepository,
        overlay: overlayRepository,
        platform: platform,
      ),
      syncOnResume: SyncDimmerOnResumeUseCase(
        preferences: preferencesRepository,
        overlay: overlayRepository,
        platform: platform,
      ),
      setEnabled: SetDimmerEnabledUseCase(
        preferences: preferencesRepository,
        overlay: overlayRepository,
        platform: platform,
        notificationPermission: notificationPermission,
      ),
      updateIntensity: UpdateDimmerIntensityUseCase(
        preferences: preferencesRepository,
        overlay: overlayRepository,
        platform: platform,
      ),
      openBattery: OpenBatterySettingsUseCase(
        overlay: overlayRepository,
        platform: platform,
      ),
    );

    return DimAppScope._(dimmerViewModel: viewModel);
  }

  void dispose() {
    dimmerViewModel.dispose();
  }
}
