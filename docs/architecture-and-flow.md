# Dim It — architecture & end-to-end flow (KT)

This document is a **knowledge transfer** guide for the Flutter layer of **Dim It**: how screens, state, domain logic, data, and Android native code work together to provide **system-wide screen dimming** (overlay below hardware minimum brightness).

---

## What the app does (product)

1. User sets **OFF/ON** and a **0–100%** dim strength in the Flutter UI.
2. On **Android**, when ON, a **foreground service** draws a **full-screen, touch-through, semi-transparent black overlay** over everything (`WindowManager` + `TYPE_APPLICATION_OVERLAY`).
3. Edge cases (keyguard, battery, gestures, accessibility) are handled mainly on **Android (Kotlin)**; Flutter orchestrates **permissions**, **persistence**, and **MethodChannel** commands.

**iOS:** There is no system-wide overlay API. The same UI runs, but only **local** prefs/state change; the disclaimer is shown on the home screen.

---

## Clean architecture (layers)

Dependencies point **inward**: UI → ViewModel → Use cases → Repository interfaces (domain). **Data** implements those interfaces and talks to **platform / prefs / plugins**.

```mermaid
flowchart TB
  subgraph presentation [presentation]
    Page[DimmerHomePage]
    VM[DimmerViewModel]
    W[dimmer_toggle_widgets]
    Page --> VM
    Page --> W
  end
  subgraph domain [domain]
    UC[Use cases]
    REPO[Repository interfaces]
    ENT[Entities]
    UC --> REPO
    UC --> ENT
  end
  subgraph data [data]
    REPOI[Repository implementations]
    DS[Data sources]
    REPOI --> DS
  end
  VM --> UC
  REPOI -.implements.-> REPO
  DS --> Channel[MethodChannel / SharedPreferences / permission_handler]
```

---

## Folder map (Flutter `lib/`)

| Area | Path | Role |
|------|------|------|
| Entry | [`lib/main.dart`](../lib/main.dart) | `WidgetsFlutterBinding.ensureInitialized()`, `runApp(const DimItApp())`. |
| App shell | [`lib/app/dim_it_app.dart`](../lib/app/dim_it_app.dart) | Creates **`DimAppScope`** once, owns **`DimmerViewModel`**, builds `MaterialApp` + home. |
| Theme | [`lib/app/dim_it_theme.dart`](../lib/app/dim_it_theme.dart) | Dark theme (scaffold background, card surface, slider). |
| DI | [`lib/di/dim_app_scope.dart`](../lib/di/dim_app_scope.dart) | **Composition root**: constructs data sources → repositories → use cases → `DimmerViewModel`. |
| UI | [`lib/presentation/pages/dimmer_home_page.dart`](../lib/presentation/pages/dimmer_home_page.dart) | Home screen, `WidgetsBindingObserver` (resume), listens to ViewModel, SnackBars. |
| UI | [`lib/presentation/widgets/dimmer_toggle_widgets.dart`](../lib/presentation/widgets/dimmer_toggle_widgets.dart) | OFF/ON radio-style row (`DimmerToggleRow`, `DimmerRadioLabel`). |
| State | [`lib/presentation/view_model/dimmer_view_model.dart`](../lib/presentation/view_model/dimmer_view_model.dart) | `ChangeNotifier`: loads/syncs state, delegates to use cases, reloads prefs after writes. |
| Domain | [`lib/domain/entities/dimmer_settings.dart`](../lib/domain/entities/dimmer_settings.dart) | `enabled` + `intensity` (0–100), `copyWith`, equality for sync. |
| Domain | [`lib/domain/entities/native_dimmer_snapshot.dart`](../lib/domain/entities/native_dimmer_snapshot.dart) | Mirror of native service state: `enabled`, `intensity`, `running`. |
| Domain | [`lib/domain/repositories/dimmer_preferences_repository.dart`](../lib/domain/repositories/dimmer_preferences_repository.dart) | Abstract: load/save `DimmerSettings` (Flutter `SharedPreferences`). |
| Domain | [`lib/domain/repositories/screen_overlay_repository.dart`](../lib/domain/repositories/screen_overlay_repository.dart) | Abstract: overlay permission, start/stop/update dimmer, native snapshot, battery settings intent. |
| Domain | [`lib/domain/services/platform_capabilities.dart`](../lib/domain/services/platform_capabilities.dart) | Abstract: `supportsSystemOverlay` (Android vs not). |
| Domain | [`lib/domain/services/notification_permission_port.dart`](../lib/domain/services/notification_permission_port.dart) | Abstract: request notification permission when needed (FGS notification). |
| Domain | [`lib/domain/usecases/bootstrap_dimmer_usecase.dart`](../lib/domain/usecases/bootstrap_dimmer_usecase.dart) | Cold start: merge prefs + native snapshot; optionally restart service if enabled + permission OK. |
| Domain | [`lib/domain/usecases/sync_dimmer_on_resume_usecase.dart`](../lib/domain/usecases/sync_dimmer_on_resume_usecase.dart) | App resume: if overlay revoked while “on”, stop service + persist OFF; else refresh service. |
| Domain | [`lib/domain/usecases/set_dimmer_enabled_usecase.dart`](../lib/domain/usecases/set_dimmer_enabled_usecase.dart) | Turn dimmer on/off: notifications → overlay settings → `startDimmer` / `stopDimmer` + prefs. |
| Domain | [`lib/domain/usecases/update_dimmer_intensity_usecase.dart`](../lib/domain/usecases/update_dimmer_intensity_usecase.dart) | Slider: save intensity; if ON on Android, `setIntensity` on native. |
| Domain | [`lib/domain/usecases/open_battery_settings_usecase.dart`](../lib/domain/usecases/open_battery_settings_usecase.dart) | Opens battery optimization intent; signals if UI should show manual hint. |
| Data | [`lib/data/datasources/dim_overlay_platform_channel.dart`](../lib/data/datasources/dim_overlay_platform_channel.dart) | `MethodChannel('com.dimit.app.dim_it/dim_overlay')` — all Android bridge calls. |
| Data | [`lib/data/datasources/dimmer_preferences_local_data_source.dart`](../lib/data/datasources/dimmer_preferences_local_data_source.dart) | Keys `dim_enabled`, `dim_intensity` via `shared_preferences`. |
| Data | [`lib/data/datasources/notification_permission_data_source.dart`](../lib/data/datasources/notification_permission_data_source.dart) | `permission_handler` for `POST_NOTIFICATIONS` flow. |
| Data | [`lib/data/platform/flutter_platform_capabilities.dart`](../lib/data/platform/flutter_platform_capabilities.dart) | `TargetPlatform.android` → `supportsSystemOverlay`. |
| Data | [`lib/data/repositories/screen_overlay_repository_impl.dart`](../lib/data/repositories/screen_overlay_repository_impl.dart) | Implements `ScreenOverlayRepository`; maps channel DTO → `NativeDimmerSnapshot`; maps `PlatformException` on start to a clear `Exception` message. |
| Data | [`lib/data/repositories/dimmer_preferences_repository_impl.dart`](../lib/data/repositories/dimmer_preferences_repository_impl.dart) | Implements `DimmerPreferencesRepository` using local data source. |

---

## Android native (outside `lib/`) — where Flutter connects

| Piece | Location | Role |
|-------|----------|------|
| Channel host | `android/.../MainActivity.kt` | Registers `MethodChannel`, forwards to service / `Settings` intents. |
| Overlay + FGS | `android/.../DimForegroundService.kt` | Foreground service (`specialUse` on API 34+), `WindowManager` overlay, keyguard/screen receivers, prefs `dim_it_overlay`. |
| Manifest | `android/app/src/main/AndroidManifest.xml` | Permissions (`SYSTEM_ALERT_WINDOW`, FGS, notifications, battery exemption request), service declaration. |

Flutter **never** draws the system overlay; it only **commands** native code through the channel.

---

## End-to-end flows

### 1. App launch (`main` → first frame)

1. **`main.dart`** initializes bindings and runs **`DimItApp`**.
2. **`DimItApp`** (`dim_it_app.dart`) in `initState` builds **`DimAppScope.create()`** (`dim_app_scope.dart`):
   - Instantiates **`DimOverlayPlatformChannel`**, **`ScreenOverlayRepositoryImpl`**, **`DimmerPreferencesLocalDataSource`**, **`DimmerPreferencesRepositoryImpl`**, **`NotificationPermissionDataSource`**, **`FlutterPlatformCapabilities`**.
   - Wires **use cases** with those dependencies.
   - Creates **`DimmerViewModel`** with the use cases + `DimmerPreferencesRepository`.
3. **`DimmerHomePage`** mounts and calls **`viewModel.bootstrap()`**.
4. **`DimmerViewModel.bootstrap()`**:
   - Runs **`BootstrapDimmerUseCase`**: load **`DimmerSettings`** from prefs; on Android, read **`getNativeSnapshot()`** via repository; if native says running/enabled, **override** UI state; if enabled and overlay allowed, **`startDimmer`** to align service.
   - Compares result to stored prefs; if different, **`save`** so Flutter prefs match truth.
   - Sets `loading = false`, `notifyListeners()`.
5. **Page** rebuilds and shows the full UI (or loading spinner until step 4 completes).

### 2. User turns dimmer **ON** (Android)

1. **`DimmerHomePage`** → **`DimmerToggleRow`** → **`_onToggle(true)`** → **`viewModel.setDimmerEnabled(true)`**.
2. **`SetDimmerEnabledUseCase`**:
   - If not Android: only **save prefs** with `enabled: true` (iOS/local demo).
   - If Android: **`NotificationPermissionPort.ensureRequestedIfNeeded()`** → check **`isOverlayPermissionGranted()`**; if not, **`openOverlaySettings()`**, save **OFF**, return (user must retry after granting).
   - If granted: **`startDimmer(intensity)`** via **`ScreenOverlayRepositoryImpl`** → **`DimOverlayPlatformChannel`** → **Kotlin** starts **`DimForegroundService`**.
   - On **`PlatformException`**, repository wraps a readable **`Exception`**; use case persists **OFF** and returns message for SnackBar.
3. **ViewModel** always **`load()`** prefs after the use case and **`notifyListeners()`** so UI matches persisted state.

### 3. User turns dimmer **OFF**

1. **`setDimmerEnabled(false)`** → **`SetDimmerEnabledUseCase`**: on Android **`stopDimmer()`**; **save** `enabled: false`. On iOS, prefs only.
2. ViewModel **reloads** prefs and notifies.

### 4. User moves the **slider**

1. **`Slider.onChanged`** → **`viewModel.setIntensity(v)`**.
2. **`UpdateDimmerIntensityUseCase`**: **save** new intensity to prefs; if Android and dimmer **ON**, **`setIntensity`** on channel so native overlay alpha updates.
3. ViewModel **reloads** prefs (keeps single source of truth).

### 5. User leaves app and returns (**resume**)

1. **`DimmerHomePage`** implements **`WidgetsBindingObserver`**; on **`resumed`**, calls **`viewModel.onAppResumed()`**.
2. **`SyncDimmerOnResumeUseCase`**: if overlay permission **revoked** while UI thought ON → **stop** service, persist **OFF**; if still granted and ON → **`startDimmer`** again to recover after kills/settings.
3. ViewModel notifies → UI updates (e.g. forced OFF if permission lost).

### 6. **Battery optimization** button

1. **`openBatterySettings()`** → **`OpenBatterySettingsUseCase`** → channel **`openBatteryOptimizationSettings`** in **MainActivity**.
2. If intent fails, use case returns **`true`**; page shows a **SnackBar** with manual settings path.

### 7. iOS (and tests with platform override)

- **`FlutterPlatformCapabilities.supportsSystemOverlay`** is **false**.
- Use cases **skip** channel calls where gated by platform; **prefs** still update so OFF/ON/slider behave for **UI-only** demo.
- Widget tests use **`SharedPreferences.setMockInitialValues`** and often **`debugDefaultTargetPlatformOverride = iOS`** to avoid hanging on **`MethodChannel`**.

---

## Dependency inversion (why it’s structured this way)

- **`DimmerViewModel`** depends on **use cases** and **`DimmerPreferencesRepository`**, not on `MethodChannel` or `permission_handler`.
- **Use cases** depend on **`ScreenOverlayRepository`**, **`DimmerPreferencesRepository`**, **`PlatformCapabilities`**, **`NotificationPermissionPort`** — all **abstractions** in `domain/`.
- **`data/`** provides **one implementation per abstraction**, swappable for tests or another platform.

---

## Quick “where do I change X?”

| Change | Where to look |
|--------|----------------|
| UI layout / copy on home | `presentation/pages/dimmer_home_page.dart`, `presentation/widgets/dimmer_toggle_widgets.dart` |
| Business rules for ON/OFF | `domain/usecases/set_dimmer_enabled_usecase.dart` |
| Merge logic at startup | `domain/usecases/bootstrap_dimmer_usecase.dart` |
| Resume / permission revoked | `domain/usecases/sync_dimmer_on_resume_usecase.dart` |
| Channel method names / args | `data/datasources/dim_overlay_platform_channel.dart` + `MainActivity.kt` |
| Overlay behavior, keyguard, FGS | `DimForegroundService.kt` |
| New persisted field | Entity `dimmer_settings.dart`, local data source keys, use cases that read/write |
| Wire new dependency | `di/dim_app_scope.dart` |

---

## Related doc

Functional spec and Android edge-case checklist: [`docs/screen-dimmer-plan.md`](screen-dimmer-plan.md).
