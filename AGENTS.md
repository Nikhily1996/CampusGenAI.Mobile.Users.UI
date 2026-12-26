# AGENTS.md — CampusGenAI Mobile (Teacher App)

Shared context for developers and AI coding agents working on `CampusGenAI.Mobile.Users.UI`.

## App Overview & Primary Focus
- **Product:** A modern **Flutter** mobile app for **teachers at schools in India**.
- **Primary Purpose:** Allow teachers to securely log in and perform daily classroom and academic activities such as **marking attendance**, **posting exam results**, viewing schedules/classes, and related teacher workflows.
- **Target Platforms:** **Android** and **iOS** (primary). Avoid unnecessary platform-specific `dart:io` imports inside `lib/` so Flutter Web preview keeps working where practical.
- **Backend:** Connects to the **CampusGenAI GateKeeper API** via `lib/config/app_config.dart` (`http://localhost:5293` in local/debug builds, prod URL in release builds, overridable with `--dart-define=API_BASE_URL=...`).

## Source of Truth Docs
Keep this file concise and read the focused docs before making feature or UI changes:
- **Product scope & workflows:** [docs/PRODUCT.md](docs/PRODUCT.md)
- **Design system, styling & Android/iOS UI rules:** [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md)

## Current Codebase Status
- The initial scaffold in `lib/` currently contains a **Parent/Student** portal prototype (login + school discovery, `Auth OK`, `Timetable`, and `Results` tabs, calling `/api/auth/*`, `/api/portal/parent/*`, and `/api/portal/student/*`), even though `UserProfile` already includes `staffId`.
- **Direction:** New product development should focus on **teacher** workflows as defined in `docs/PRODUCT.md`. When replacing or migrating existing Parent/Student code, do so intentionally and keep tests updated.

## Architecture & Folder Conventions
Current layered layout under `lib/`:
- `lib/main.dart` — App bootstrap, dependency wiring, root `MaterialApp` theme.
- `lib/models/` — Immutable data models with `fromJson` / `toJson` parsing.
- `lib/services/` — HTTP API clients (`GatekeeperApiClient`); throw typed exceptions (`GatekeeperApiException`).
- `lib/state/` — State management via `ChangeNotifier` (`AuthSessionController`). Keep business logic and API orchestration out of widgets.
- `lib/screens/` — Screen-level widgets that bind to controllers.

Target additions as features grow (for consistent styling across all features):
- `lib/theme/` — Centralized theme tokens (`app_theme.dart`, `app_colors.dart`, `app_typography.dart`, `app_spacing.dart`).
- `lib/widgets/` — Shared, reusable UI components (buttons, cards, status banners, empty/error states, form fields).

## Styling & Development Guardrails
- Follow [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) for **all** new screens and components.
- Use **Material 3** via `package:material_ui/material_ui.dart` (consistent with the project's existing imports).
- **Never hardcode** raw brand colors, font sizes, or magic spacing in feature screens once `lib/theme/` tokens exist; read from `Theme.of(context).colorScheme`, `Theme.of(context).textTheme`, and shared spacing constants.
- Support both **light and dark** color schemes cleanly.
- Design for **both Android and iOS**: respect `SafeArea`, minimum touch targets (48dp / 44pt), keyboard/view-inset handling, and adaptive dialogs/pickers/back navigation where appropriate.
- Always implement **loading, empty, and error (with retry)** states for network-backed screens.
- Keep `dart analyze` clean and preserve/update `Key(...)` selectors used by widget tests.

## Common Commands
Run from `CampusGenAI.Mobile.Users.UI/`:
```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```
For Android local dev against the GateKeeper API over USB/wireless ADB:
```powershell
adb reverse tcp:5293 tcp:5293
```
(Then set the GateKeeper API URL in the app's login screen settings to `http://localhost:5293`.)
