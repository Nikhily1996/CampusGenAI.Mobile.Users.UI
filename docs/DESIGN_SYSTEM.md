# Design System & Styling Guide — CampusGenAI Teacher App

Single source of truth for visual styling, layout, platform behavior, and UI consistency across **Android** and **iOS**.

## Where Styling Lives
To keep styling consistent across all features and developers, split guidelines and enforcement into two places:
1. **Documentation (this file):** `docs/DESIGN_SYSTEM.md` — rules, tokens, component usage, and platform standards for humans and AI agents.
2. **Code (target structure under `lib/`):**
   - `lib/theme/app_colors.dart` — Color palette / seed & semantic status colors (success, warning, danger, info, attendance statuses).
   - `lib/theme/app_spacing.dart` — Shared spacing, padding, gap, and border-radius constants.
   - `lib/theme/app_typography.dart` — Shared `TextTheme` hierarchy overrides.
   - `lib/theme/app_theme.dart` — Light & Dark `ThemeData` builders wired into `MaterialApp` in `lib/main.dart`.
   - `lib/widgets/` — Reusable UI components (cards, buttons, status pills, empty/error states, section headers, form inputs).

> **Rule:** Feature screens in `lib/screens/` must consume `Theme.of(context)`, `lib/theme/*` constants, and `lib/widgets/*` components instead of hardcoding hex colors, font sizes, or magic padding numbers.

*(Current state note: `lib/main.dart` currently uses a minimal inline `ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0))` with `useMaterial3: true`. Extract it into `lib/theme/` as the first styling foundation task.)*

---

## Visual Direction
- **Modern, calm, and high-legibility:** Built for teachers scanning rosters, attendance lists, and mark sheets quickly in bright classrooms.
- **Material 3 foundation** via `package:material_ui/material_ui.dart` (the package already used in this repo).
- **Clear hierarchy:** Bold screen titles, concise secondary metadata, generous whitespace, and crisp status indicators.

## Colors
- **Brand seed (current baseline):** `#1565C0` (blue) — update in `lib/theme/app_colors.dart` if final branding changes.
- **Light & Dark themes:** Both must be supported. Never assume a white background or black text — always read from `Theme.of(context).colorScheme` (`surface`, `onSurface`, `surfaceContainerLow`, `primary`, `onPrimary`, `error`, `outlineVariant`).
- **Semantic status colors** (define once in a `ThemeExtension` for light & dark):
  - **Success / Present / Published:** Green tones with accessible foreground contrast.
  - **Warning / Late / Draft:** Amber tones.
  - **Danger / Absent / Error:** Red tones (`colorScheme.error` where standard).
  - **Neutral / Excused / Unmarked:** Muted slate/gray tones.
- Never rely on color **alone** for status (e.g., pair attendance colors with labels/icons like `P`, `A`, `L`).

## Typography
- Use `Theme.of(context).textTheme` roles consistently:
  - `headlineSmall` / `titleLarge` — Screen titles and key summary numbers.
  - `titleMedium` — Card titles, section headers, student names in rosters.
  - `bodyMedium` — Primary content and form labels.
  - `bodySmall` / `labelMedium` — Secondary metadata (roll number, class/section, timestamps).
  - `labelLarge` — Buttons and interactive chips.
- Use tabular numerals (`FontFeature.tabularFigures()`) for **marks, roll numbers, and attendance counts** so columns align cleanly.
- Respect system font scaling (avoid fixed-height containers that clip large text).

## Spacing, Shape & Elevation
- **8dp base grid** (with 4dp half-step):
  - `xs = 4`, `sm = 8`, `md = 12`, `lg = 16`, `xl = 24`, `xxl = 32`.
- **Default screen horizontal padding:** `16` (adapt comfortably on wider screens/tablets with max content width constraints).
- **Card padding:** `16`.
- **Corner radii:**
  - Buttons / text fields: `12`
  - Cards / sheets: `16`
  - Chips / status pills: pill (`999`) or `8`
- **Elevation:** Prefer subtle tonal surface differences (`surfaceContainerLow` / thin `outlineVariant` border) over heavy drop shadows for a modern, clean look.

## Android & iOS Platform Standards
- Always respect **`SafeArea`** and bottom navigation / gesture bar insets.
- **Touch targets:** Minimum **48×48 dp** (Android) / **44×44 pt** (iOS) for all interactive controls, especially attendance toggles and row actions.
- **Adaptive UX:**
  - Use platform-appropriate dialogs/pickers/back behavior where helpful (`AlertDialog.adaptive`, native scroll physics automatically provided by Flutter).
  - Ensure forms scroll smoothly and stay visible above the soft keyboard (`resizeToAvoidBottomInset: true` / `SingleChildScrollView` + `keyboardDismissBehavior`).
  - Use subtle haptic feedback (`HapticFeedback.selectionClick()`) on high-frequency toggles like marking attendance.
- **Responsive layout:** Support compact phones up to large phones/tablets without `RenderFlex` overflows.

## Standard UI States (Required on Every Data Screen)
1. **Loading:** Centered progress indicator or subtle skeleton matching the content layout; disable duplicate submit actions while busy.
2. **Empty:** Clear icon + short friendly message + primary action if applicable (e.g., *"No classes assigned yet"*).
3. **Error:** Non-technical error message + **Retry** button (never leave a blank screen or swallow errors).
4. **Submission feedback:** Clear snackbar/banner confirmation after saving or publishing (e.g., *"Attendance saved for 38 students"*).

## Teacher-Specific UX Patterns
- **Marking Attendance:**
  - Sticky summary header showing counts (Total / Present / Absent / Late).
  - Default-present quick toggle workflow so teachers only tap exceptions.
  - Explicit **Submit Attendance** button with confirmation if leaving unsaved changes.
- **Posting Results:**
  - Numeric keyboard for marks entry with immediate inline validation (`0` to `maxMarks`).
  - Clear visual distinction between **Draft** and **Published** results.
  - Confirmation dialog showing count of entries and class/exam before publishing.

## Styling Checklist for Every New Feature / PR
- [ ] Uses `Theme.of(context).colorScheme`, `textTheme`, and shared spacing/radius constants (no stray hex colors or magic sizes).
- [ ] Looks clean in both **Light** and **Dark** mode.
- [ ] Checked for **Android and iOS** safe areas, keyboard avoidance, and ≥ 48dp / 44pt touch targets.
- [ ] Includes **Loading**, **Empty**, **Error + Retry**, and **Success feedback** states.
- [ ] Status badges pair color with text/icons for accessibility.
- [ ] Reuses shared widgets from `lib/widgets/` instead of duplicating patterns.
