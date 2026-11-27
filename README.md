# CampusLife — Sharif Mobile Programming HW2 (`403106668`)

**CampusLife** is a local-first Flutter academic life & semester organizer built for the Sharif University Mobile Programming course (HW2), supporting bilingual Persian (RTL, Jalali/`shamsi_date`) and English (LTR, Gregorian) workflows with Light and Dark themes.

---

## Application Identity & Specification Note

- **App Display Name**: `403106668` ([`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml))
- **Android Application ID (`Package Name`)**: `ir.sharif.mp.std403106668` ([`build.gradle.kts`](android/app/build.gradle.kts))

> **Technical Note (`MP_HW2.pdf` compatibility adjustment)**:  
> The assignment brief specifies `ir.sharif.mp.{std_id}`, which would produce `ir.sharif.mp.403106668`. Android's `AAPT2` resource linker rejects package segments beginning with a numeric digit (`error: attribute 'package' in <manifest> tag is not a valid Android package name`). To satisfy Android packaging rules while preserving the exact student ID and required `403106668` display label, the `std` prefix (`ir.sharif.mp.std403106668`) was used.

---

## Implemented Features

- **Splash, Onboarding & Security Lock**:
  - Branded splash screen and interactive onboarding flow.
  - App lock screen with custom PIN pad and optional biometric authentication via `local_auth` (`FlutterFragmentActivity` in `MainActivity.kt`).
- **Home Dashboard**:
  - Active semester overview, GPA/task progress indicators, today's classes, and urgent/upcoming deadlines with status badges.
- **Weekly Timetable**:
  - Day-by-day class schedule view with room/instructor metadata and automatic schedule conflict detection (`schedule_conflict.dart`).
- **Courses & Course Details**:
  - Course list and creation/edit sheets with custom color picking.
  - Detailed per-course 4-tab view covering **Assignments**, **Projects** (with phases and subtasks), **Exams & Quizzes** (including preparation level slider), and **Checklist/Overview**, plus deadline extension history.
- **Academic Calendar**:
  - Monthly and weekly views with seamless **Jalali (Shamsi)** and **Gregorian** calendar toggling (`shamsi_date`) and event CRUD.
- **Global Search & Notifications**:
  - Cross-entity global search across courses, tasks, projects, exams, and events.
  - Local notification scheduling (`flutter_local_notifications`) and in-app notification center.
- **Profile, Semester Management & Data Backup**:
  - Student profile, language (`FA`/`EN`), calendar system, theme (`Light`/`Dark`), and security preferences persisted with `shared_preferences`.
  - Semester management with end-of-semester archiving (no task carryover).
  - JSON backup export (`share_plus`) and validated atomic restore (`file_picker`).

---

## Architecture & Project Structure

```text
lib/
├── core/
│   ├── l10n/          # Bilingual Persian (RTL) & English (LTR) strings
│   ├── theme/         # Light/Dark Material 3 theme, colors, typography (BNazanin / Inter), spacing, radius
│   ├── utils/         # Jalali/Gregorian date formatters, Persian digits, status evaluator, conflict detection
│   └── widgets/       # Reusable UI components (cards, badges, pickers, PIN pad, segmented bar, logo)
├── data/
│   ├── database/      # Drift (SQLite) schema (12 tables), generated code, initial seed data
│   ├── models/        # Domain models and app preferences
│   ├── repositories/  # Reactive multi-table streams, CRUD, archive, global search, DB metrics
│   └── services/      # Local notifications, biometric/PIN security, JSON backup/restore
├── features/
│   ├── auth/          # Splash, Onboarding, Lock Screen
│   ├── calendar/      # Calendar screen
│   ├── common/        # Shared form bottom sheets & status UI helpers
│   ├── courses/       # Courses list & Course Details screen
│   ├── home/          # Home dashboard
│   ├── notifications/ # Notification center
│   ├── profile/       # Profile, Semester Management, Data Management screens
│   ├── search/        # Global search screen
│   ├── shell/         # 5-tab bottom navigation shell
│   └── timetable/     # Weekly timetable screen
├── providers/         # Riverpod providers
└── main.dart
test/
├── unit_domain_test.dart     # Domain logic, repository, and backup/restore unit tests
└── widget_screens_test.dart  # Responsive Light RTL & Dark LTR widget/navigation tests
```

---

## Build & Verification

```bash
# Static analysis
dart analyze lib test

# Automated unit & widget tests
flutter test --no-pub --reporter=expanded

# Release APK
flutter build apk --release
```
