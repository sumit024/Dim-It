---
name: Dimly-style Android dimmer
overview: Build a Dimly-inspired Flutter UI that controls a native Android foreground service adding a full-screen, touch-through overlay whose alpha maps to your slider. Address keyguard, Doze/battery kills, gestures, and accessibility with explicit WindowManager flags, lifecycle receivers, and user-facing permission/deferred-setup flows.
todos:
  - id: android-service-overlay
    content: "Add DimForegroundService + WindowManager overlay (flags: NOT_TOUCHABLE, NOT_FOCUSABLE, TYPE_APPLICATION_OVERLAY), MethodChannel from MainActivity, manifest permissions (overlay, FGS specialUse, POST_NOTIFICATIONS)."
    status: pending
  - id: edge-cases-keyguard
    content: Implement keyguard/screen receivers + alpha 0 while locked; restore from prefs on unlock/service start.
    status: pending
  - id: edge-cases-a11y-battery
    content: Set overlay importantForAccessibility NO_HIDE_DESCENDANTS; foreground notification; optional battery optimization intent + in-app copy.
    status: pending
  - id: flutter-ui-prefs
    content: Build Dimly-style dark UI (OFF/ON, slider, %), shared_preferences + channel integration; iOS stub message.
    status: pending
  - id: manual-qa
    content: "Manual test matrix: gestures, lock/unlock, permission revoke, TalkBack spot-check, rotation/notch."
    status: pending
isProject: true
---

# Dimly-style screen dimmer (Flutter + Android)

## Scope and constraints

- **Android (primary):** System-wide dimming below hardware minimum is done with a **semi-transparent full-screen overlay** (`WindowManager` + `TYPE_APPLICATION_OVERLAY`), not by lowering `SCREEN_BRIGHTNESS` alone. This matches how apps like [Dimly](https://play.google.com/store/apps/details?id=com.metapass.dimly) behave conceptually.
- **iOS:** There is **no supported API** for the same system-wide overlay. The plan keeps iOS as a **stub** (explain limitation / optional in-app brightness slider for the Flutter screen only) unless you later add a separate approach.
- **Branding:** Recreate the **layout and interaction** (dark theme, icon, OFF/ON, slider, percentage). Use your own assets/name (`dim_it`) to avoid copying another app’s store listing or trademarked branding verbatim.

## Current codebase

- Stock template: [`lib/main.dart`](../lib/main.dart) is the default counter app; [`MainActivity.kt`](../android/app/src/main/kotlin/com/dimit/app/dim_it/MainActivity.kt) has no platform channel; [`AndroidManifest.xml`](../android/app/src/main/AndroidManifest.xml) has no overlay/service permissions.

## Architecture

```mermaid
flowchart LR
  subgraph flutter [Flutter]
    UI[HomeScreen Dimly UI]
    Channel[MethodChannel dim_overlay]
    Prefs[shared_preferences]
    UI --> Channel
    UI --> Prefs
  end
  subgraph android [Android]
    Main[MainActivity]
    Svc[DimForegroundService]
    WM[WindowManager overlay View]
    BR[BroadcastReceivers]
    Main --> Channel
    Channel --> Svc
    Svc --> WM
    BR --> Svc
  end
```

- **Flutter** owns the control UI, persists **on/off** and **intensity (0–100%)**, and calls a **MethodChannel** to start/stop/update the overlay.
- **Android** hosts a **foreground service** that owns the overlay `View` and survives when the activity is backgrounded (within OS rules). **SharedPreferences** (Android) mirroring the same keys lets the service **restore state** after process death.

## Android native implementation (core)

1. **Foreground service** (e.g. [`android/app/src/main/kotlin/.../DimForegroundService.kt`](../android/app/src/main/kotlin/com/dimit/app/dim_it/DimForegroundService.kt))
   - `startForeground()` with a **low-importance / silent channel** notification (user-visible but minimal), required so Doze and background limits are less likely to kill the overlay path immediately.
   - **Android 14+:** Declare `android:foregroundServiceType="specialUse"` on the service and the `PROPERTY_SPECIAL_USE_FGS_SUBTYPE` property with a concrete description (e.g. maintaining a screen dim overlay). Add `FOREGROUND_SERVICE_SPECIAL_USE` (and `FOREGROUND_SERVICE` where required). See [Foreground service types](https://developer.android.com/develop/background-work/services/fgs/service-types).
2. **Overlay window**
   - `WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY` (target **minSdk 26** in [`android/app/build.gradle.kts`](../android/app/build.gradle.kts) — bump from Flutter default if it is below 26, since this is the supported overlay type).
   - **Touch / gesture conflicts:** set **`FLAG_NOT_TOUCHABLE`** (and typically **`FLAG_NOT_FOCUSABLE`**) so **all touches and system gestures pass through** to apps below. The overlay is visual-only.
   - Layout: `MATCH_PARENT` overlay; a simple `FrameLayout` or `View` with background color and **alpha** derived from intensity (e.g. map 0% = transparent, 100% = near-black — tune so “30%” matches perceived dimming).
   - **Display cutouts / rotation:** use appropriate layout flags (`FLAG_LAYOUT_NO_LIMITS` or `LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES` as needed) so dimming covers the full visible area on notched devices.
3. **MethodChannel** (register in [`MainActivity.kt`](../android/app/src/main/kotlin/com/dimit/app/dim_it/MainActivity.kt) or a small `DimOverlayPlugin` class)
   - Commands: `isOverlayPermissionGranted`, `openOverlaySettings`, `startDimmer`, `stopDimmer`, `setIntensity`, `isDimmerRunning` (optional).
   - Service start uses `Context.startForegroundService()` on O+.

## Edge cases (what breaks dimmers and how to handle them)

| Risk | Mitigation |
|------|------------|
| **Lock screen / keyguard** | Overlay on top of PIN/pattern can **obscure** the lock UI even if touches pass through. Register **`ACTION_SCREEN_OFF` / `ACTION_USER_PRESENT`** (and/or poll **`KeyguardManager.isKeyguardLocked()`** on `ACTION_SCREEN_ON`) and **detach or set overlay alpha to 0** while keyguard is shown; **reapply** saved intensity when unlocked. Optionally hide on `ACTION_SCREEN_OFF` to reduce OLED burn-in concerns. |
| **Battery optimization / process death** | Use **foreground service** + persistent notification; add in-app flow to **`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`** (or `ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS`) with clear copy. On service `onCreate`, **read saved prefs** and re-show overlay if user had dimming on. |
| **Gesture conflicts** | **`FLAG_NOT_TOUCHABLE`** on the overlay window so it never steals taps, swipes, or edge back. |
| **Accessibility (TalkBack, etc.)** | On the overlay root view, set **`importantForAccessibility = NO_HIDE_DESCENDANTS`** (or `NO`) so the overlay is **ignored** in the accessibility tree and does not block exploration of underlying UI. Document that some OEM-specific a11y features can still behave oddly with any overlay — keyguard hiding is the main UX fix. |
| **Overlay permission revoked** | If `Settings.canDrawOverlays()` becomes false, stop the service and clear “on” state or show a banner in Flutter. |
| **Android 13+ notifications** | Request **`POST_NOTIFICATIONS`** so the foreground notification can be shown reliably. |

## Manifest and permissions ([`AndroidManifest.xml`](../android/app/src/main/AndroidManifest.xml))

- `SYSTEM_ALERT_WINDOW` (declared; runtime flow opens `Settings.ACTION_MANAGE_OVERLAY_PERMISSION`).
- `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_SPECIAL_USE` (and types aligned with your `targetSdk`).
- `POST_NOTIFICATIONS` (API 33+).
- `WAKE_LOCK` only if you add explicit wake logic (often unnecessary if you only follow screen/keyguard events).
- Register the **service** and optionally a **`BroadcastReceiver`** for screen/keyguard-related intents (exported=false where possible).

## Flutter layer

- **Dependencies:** [`shared_preferences`](https://pub.dev/packages/shared_preferences) for persisting intensity and ON state; [`permission_handler`](https://pub.dev/packages/permission_handler) simplifies overlay, notification, and battery-exemption checks (or implement battery/settings intents via platform channel only — your choice for minimal deps).
- **UI:** Replace [`lib/main.dart`](../lib/main.dart) with a **dark-themed** home screen matching your reference: centered moon/app icon, title, card with **OFF/ON** (`SegmentedButton` or custom toggles), `Slider`, and **percentage** text. On ON: chain **notification permission** (if needed) → **overlay permission** → start service with current intensity. On intensity change: update prefs + channel.
- **iOS:** `home` can show a short “System-wide dimming is only available on Android” and still show the same UI for consistency (controls no-op or adjust in-app theme only).

## Testing checklist (manual)

- Turn dimmer ON, leave app: overlay remains; interact with Chrome, keyboard, nav gestures.
- Lock device with dimmer ON: **lock screen readable**, unlock restores dim.
- Revoke “Display over other apps”: app handles gracefully.
- Enable aggressive battery saver / restrict app: verify notification + optional exemption prompt.
- TalkBack: traverse another app with dimmer on — overlay should not capture focus.
- Rotation, notch, **split-screen** (overlay should still cover assigned display or document limitation).

## File touch list (expected)

- [`lib/main.dart`](../lib/main.dart) — new UI + channel calls.
- New: `lib/dim_overlay_channel.dart` (or similar) — typed wrapper around MethodChannel.
- [`android/app/src/main/kotlin/com/dimit/app/dim_it/MainActivity.kt`](../android/app/src/main/kotlin/com/dimit/app/dim_it/MainActivity.kt) — channel registration.
- New: `DimForegroundService.kt`, optional `ScreenStateReceiver.kt`.
- [`android/app/src/main/AndroidManifest.xml`](../android/app/src/main/AndroidManifest.xml) — permissions, service, receiver.
- [`android/app/build.gradle.kts`](../android/app/build.gradle.kts) — `minSdk` 26 if needed.
- [`pubspec.yaml`](../pubspec.yaml) — dependencies.

No changes required to iOS native code for the first milestone beyond optional copy in Flutter.
