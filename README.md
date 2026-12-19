# Aurelia Wellness / Pill Reminder

## Architecture

The Dart source is organized by feature rather than placing every screen in one directory:

- `features/home/presentation/pages`
- `features/water/presentation/pages`
- `features/medicine/presentation/pages`
- `features/insights/presentation/pages`
- `features/profile/presentation/pages`
- `features/settings/presentation/pages`
- `features/splash/presentation/pages`
- `features/shell/presentation`

Shared UI lives in `widgets/`; theme and palette live in `core/`; the SQLite-backed app data source remains in `data/`.

## State and persistence decisions

- SQLite (`sqflite`) remains the local persistence engine. It is already used by the project and is a sensible offline-first choice for structured medication and hydration data.
- `AppStore` remains the single source of truth exposed through `ChangeNotifier`. This avoids introducing a second state-management dependency and duplicate state while keeping the existing screens compatible.
- `WaterTracker` is a small compatibility facade over `AppStore`; it does not own duplicate persisted state.
- `go_router` owns top-level navigation and medicine add/edit routes.

## Medicine flow

Both the top-right plus action and the floating Add medicine action open the same GoRouter route. The form returns a `MedicineEntry`; the medicines screen persists it through `AppStore`. Edit uses the same form and preserves the medicine ID. Deletion remains confirmation-protected.

## Run

1. Run `flutter pub get`.
2. Run `dart format lib`.
3. Run `flutter analyze`.
4. Run `flutter test`.
5. Run on a physical Android device and verify permissions, alarms, notification delivery, date rollover, and app restart persistence.

## Validation note

This archive was structurally inspected and its imports were checked, but a Flutter/Dart SDK was not available in the editing environment. Therefore `flutter pub get`, analyzer, build, and device-level notification tests could not be executed here. Do not treat the app as release-certified until those checks pass.
