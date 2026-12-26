# Product Context — CampusGenAI Teacher App

## Overview
`CampusGenAI.Mobile.Users.UI` is a modern cross-platform Flutter mobile application (**Android & iOS**) built specifically for **teachers at schools in India**.

It connects to the **CampusGenAI GateKeeper API** to give teachers a fast, reliable mobile companion for daily classroom and academic tasks.

## Target Users
- **Primary User:** School **teachers** (staff accounts in multi-tenant / multi-school CampusGenAI deployments).
- **Operating Context:** Indian schools — mobile-first, often used quickly between or during classes, sometimes on variable mobile/Wi-Fi networks and mid-range Android devices as well as iPhones.

## Primary Workflows & Feature Scope
1. **Authentication & School Discovery**
   - Discover schools by email address.
   - Sign in with school code, email, and password.
   - Token refresh, session verification (`/api/auth/me`), and secure sign-out.
   - Configurable API base URL for development/testing environments.
2. **Marking Attendance** *(planned / core)*
   - Select assigned class, section, and date/period.
   - Fast bulk marking (default present, quick toggle for absent/late/excused).
   - Clear summary count and confirmation before submission.
   - Graceful handling of network failures and clear submission status.
3. **Posting Exam Results** *(planned / core)*
   - Select exam/paper, class, section, and subject.
   - Enter/edit student marks with instant validation (e.g., `0 ≤ marks ≤ maxMarks`).
   - Support saving progress and clear confirmation before publishing results.
4. **Additional Teacher Activities** *(future expansion)*
   - Viewing teacher timetable / assigned classes & subjects.
   - Announcements, homework/assignments, or student remarks as prioritized.

## Target Platforms
- **Android** (primary mobile target)
- **iOS** (primary mobile target)
- **Web** (convenient for quick local UI previews; keep core Dart code free of unnecessary `dart:io` dependencies)

## Current State vs. Target Direction
- **Current scaffold in `lib/`:** Contains an initial **Parent & Student** authentication and portal prototype (`Timetable`, `Results`, and `Auth OK` tabs; `/api/portal/parent/*` and `/api/portal/student/*`).
- **Target direction:** Evolve the app into a dedicated **Teacher** experience centered on marking attendance, posting results, and teacher classroom activities.

## Product & UX Principles
- **Speed for classroom use:** Minimize taps for repetitive tasks like taking attendance or entering marks.
- **Clarity & safety:** Show explicit summaries/confirmations before irreversible actions (e.g., publishing results).
- **Modern & consistent:** Every screen follows [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) so the app feels cohesive on both Android and iOS.
- **Resilient networking:** Surface clear loading, empty, retry, and error states (including HTTP 403 / lockout messages from GateKeeper).
