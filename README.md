# CampusLife

**A local-first bilingual academic life & semester organizer built with Flutter.**
**دستیار آفلاین و دوزبانه مدیریت زندگی تحصیلی و ترم دانشگاهی ساخته‌شده با فلاتر.**

![Flutter](https://img.shields.io/badge/Flutter-App-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%5E3.13.5-0175C2?logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Linux-455A64)
![Local--First](https://img.shields.io/badge/Storage-Drift%20%2F%20SQLite-2E7D32)
![Localization](https://img.shields.io/badge/Languages-FA%20(RTL)%20%7C%20EN%20(LTR)-6A1B9A)

[English](#english) · [فارسی](#persian)

---

<a id="english"></a>

## Overview

**CampusLife** is a local-first Flutter academic organizer designed for managing university semesters, classes, assignments, projects, exams, and calendars completely offline. It supports full bilingual switching between **Persian (RTL, Jalali/Shamsi calendar)** and **English (LTR, Gregorian calendar)**, paired with Material 3 Light and Dark themes.

## Key Features

- **Splash, Onboarding & App Lock**: Branded splash screen, interactive onboarding flow, custom PIN pad lock screen, and optional biometric authentication via `local_auth` (`FlutterFragmentActivity` on Android).
- **Home Dashboard**: Active semester overview, progress indicators, today's class schedule, and urgent/upcoming deadlines with status badges.
- **Weekly Timetable**: Day-by-day class schedule with room/instructor metadata and automatic schedule conflict detection (`schedule_conflict.dart`).
- **Courses & Course Details**: Course CRUD with custom color selection and a 4-tab per-course view covering **Assignments**, **Projects** (with phases and subtasks), **Exams & Quizzes** (with preparation slider), and **Checklist/Overview**, plus deadline extension history.
- **Academic Calendar**: Monthly and weekly views with seamless toggling between **Jalali (Shamsi)** (`shamsi_date`) and **Gregorian** dates and full event CRUD.
- **Global Search & Notifications**: Cross-entity search across courses, tasks, projects, exams, and events, plus local notification scheduling (`flutter_local_notifications`) and an in-app notification center.
- **Profile, Semester Archiving & Backup**: Student profile, language (`FA`/`EN`), calendar system, theme (`Light`/`Dark`), and security preferences stored in `shared_preferences`. Includes end-of-semester archiving (without task carryover), JSON backup export (`share_plus`), and validated atomic restore (`file_picker`).

## Tech Stack & Dependencies

Key packages declared in `pubspec.yaml` (Dart SDK `^3.13.5`):

| Package | Version | Purpose |
| :--- | :---: | :--- |
| `flutter_riverpod` | `^3.5.0` | Reactive state management and provider graph |
| `drift` / `drift_flutter` | `^2.35.4` / `^0.3.1` | Type-safe SQLite database (12 tables) & reactive streams |
| `sqlite3_flutter_libs` | `^0.6.0+eol` | Native SQLite bindings for Flutter |
| `shamsi_date` | `^1.1.1` | Jalali (Shamsi) calendar conversions and formatting |
| `intl` | `^0.20.3` | Date/number formatting and localization helpers |
| `flutter_local_notifications` | `22.3.3` | Scheduled local reminders (hosted via `pub.flutter-io.cn`) |
| `timezone` | `^0.11.2` | Timezone-aware notification scheduling |
| `local_auth` | `^3.0.2` | Biometric authentication (fingerprint / face unlock) |
| `file_picker` | `^13.4.1` | Selecting JSON backup files for restore |
| `share_plus` | `^13.3.1` | Exporting/sharing JSON backup snapshots |
| `shared_preferences` | `^2.5.6` | Persisting theme, language, calendar, and lock settings |
| `image_picker` | `^1.2.4` | Picking profile/app images |
| `lucide_icons_flutter` | `^4.0.5` | Consistent iconography with compile-time tree shaking |
| `path_provider` / `path` | `^2.1.6` / `^1.9.1` | App documents directory resolution for SQLite storage |

**Dev dependencies:** `flutter_lints` (`^6.0.0`), `drift_dev` (`^2.35.3`), `build_runner` (`^2.17.1`), `flutter_launcher_icons` (`^0.14.4`), `mocktail` (`^1.0.5`).

**Bundled assets & fonts:** `assets/images/campus_life_logo.png`, `assets/fonts/BNazanin.ttf`, `assets/fonts/Inter.ttf`.

## Project Structure

```text
CampusLife/
├── assets/
│   ├── fonts/                   # BNazanin.ttf (FA), Inter.ttf (EN)
│   └── images/                  # campus_life_logo.png
├── lib/
│   ├── core/
│   │   ├── l10n/                # app_strings.dart (bilingual FA/EN strings)
│   │   ├── theme/               # colors, radius, spacing, typography, app_theme
│   │   ├── utils/               # date_formatter, persian_utils, schedule_conflict, status_evaluator
│   │   └── widgets/             # Reusable cards, badges, pickers, PIN pad, progress bar, logo
│   ├── data/
│   │   ├── database/            # Drift schema (tables.dart), app_database(.g).dart, seed_data.dart
│   │   ├── models/              # academic_models.dart, app_preferences.dart
│   │   ├── repositories/        # academic_repository.dart
│   │   └── services/            # backup_service, notification_service, security_service
│   ├── features/
│   │   ├── auth/                # splash_screen, onboarding_screen, lock_screen
│   │   ├── calendar/            # calendar_screen.dart
│   │   ├── common/              # form_sheets, project_form_sheets, status_ui_helpers
│   │   ├── courses/             # courses_screen, course_details_screen
│   │   ├── home/                # home_screen.dart
│   │   ├── notifications/       # notifications_screen.dart
│   │   ├── profile/             # profile_screen, semester_management_screen, data_management_screen
│   │   ├── search/              # global_search_screen.dart
│   │   ├── shell/               # main_shell.dart (5-tab bottom navigation)
│   │   └── timetable/           # timetable_screen.dart
│   ├── providers/               # app_providers.dart (Riverpod)
│   └── main.dart
├── test/
│   ├── unit_domain_test.dart    # Domain logic, repository & backup/restore tests
│   └── widget_screens_test.dart # Responsive Light RTL & Dark LTR widget tests
├── android/                     # minSdk 24, Java/Kotlin 17, core library desugaring
├── ios/
├── linux/
└── pubspec.yaml
```

## Prerequisites & Getting Started

- **Flutter SDK** compatible with Dart `^3.13.5`
- **Android SDK** with `minSdk = 24` and **JDK 17** (core library desugaring is enabled for `flutter_local_notifications`)

```bash
git clone https://github.com/sadranosaurusrex/CampusLife.git
cd CampusLife
flutter pub get
flutter run
```

### Analysis, Tests & Build

```bash
# Static analysis
dart analyze lib test

# Run unit & widget tests
flutter test --no-pub --reporter=expanded

# Build Android release APK (currently signed with debug key)
flutter build apk --release
```

## Notes

- **Mirror configuration**: `android/build.gradle.kts` configures mirror Maven repositories (`maven.myket.ir`, `maven.devneeds.ir`, `maven.aliyun.com`, `storage.flutter-io.cn`), and `pubspec.yaml` fetches `flutter_local_notifications` from `https://pub.flutter-io.cn`. Update these endpoints if your network blocks or prefers upstream registries.
- **Android package segment**: `android/app/build.gradle.kts` uses an alphabetic prefix (`std`) for the final package segment because Android's `AAPT2` rejects package segments beginning with a digit.
- **Launcher icons**: `flutter_launcher_icons` is enabled for Android (`android: true`) and disabled for iOS (`ios: false`).
- **Release signing**: The release build type uses the default debug signing configuration until a production keystore is provided.

---

<a id="persian"></a>

<div dir="rtl">

## معرفی پروژه

**CampusLife** یک اپلیکیشن آفلاین (Local-First) برای مدیریت زندگی تحصیلی و برنامه‌ریزی ترم دانشگاهی با فلاتر است. این پروژه امکان مدیریت دروس، تکالیف، پروژه‌ها، امتحانات و تقویم دانشگاهی را با پشتیبانی کامل از زبان **فارسی (راست‌چین و تقویم شمسی)** و **انگلیسی (چپ‌چین و تقویم میلادی)** و دو تم **روشن و تاریک** (Material 3) فراهم می‌کند.

## قابلیت‌های کلیدی

- **صفحه اسپلش، معرفی اولیه و قفل امنیتی**: اسپلش اختصاصی، اسلایدر آنبوردینگ، قفل برنامه با پین‌کد سفارشی و امکان ورود بیومتریک با `local_auth` (پیکربندی‌شده با `FlutterFragmentActivity` در اندروید).
- **داشبورد خانه**: نمایش خلاصه ترم فعال، شاخص‌های پیشرفت، کلاس‌های امروز و ددلاین‌های فوری و پیش‌رو همراه با برچسب وضعیت.
- **برنامه هفتگی**: نمایش روزبه‌روز کلاس‌ها همراه با نام استاد/اتاق و تشخیص خودکار تداخل زمانی کلاس‌ها (`schedule_conflict.dart`).
- **مدیریت دروس و جزئیات درس**: ایجاد/ویرایش دروس با انتخاب رنگ دلخواه و صفحه جزئیات ۴ تبه شامل **تکالیف**، **پروژه‌ها** (دارای فاز و زیرتسک)، **امتحانات و کوییزها** (با اسلایدر میزان آمادگی) و **چک‌لیست/نمای کلی** همراه با تاریخچه تمدید ددلاین‌ها.
- **تقویم تحصیلی**: نمای ماهانه و هفتگی با جابه‌جایی آنی بین تقویم **شمسی (جلالی)** (`shamsi_date`) و **میلادی** و مدیریت کامل رویدادها (CRUD).
- **جست‌وجوی سراسری و اعلان‌ها**: جست‌وجوی یکپارچه بین دروس، تکالیف، پروژه‌ها، امتحانات و رویدادها؛ زمان‌بندی اعلان‌های محلی (`flutter_local_notifications`) و مرکز اعلان‌های درون‌برنامه‌ای.
- **پروفایل، آرشیو ترم و پشتیبان‌گیری**: ذخیره اطلاعات پروفایل، زبان (`FA`/`EN`)، نوع تقویم، تم (`Light`/`Dark`) و تنظیمات امنیتی در `shared_preferences`. پشتیبانی از آرشیو پایان ترم (بدون انتقال تکالیف)، خروجی گرفتن از فایل پشتیبان JSON (`share_plus`) و بازیابی اتمیک و اعتبارسنجی‌شده (`file_picker`).

## فناوری‌ها و وابستگی‌ها

مهم‌ترین پکیج‌های تعریف‌شده در `pubspec.yaml` (نسخه Dart SDK برابر `^3.13.5`):

| پکیج | نسخه | کاربرد |
| :--- | :---: | :--- |
| `flutter_riverpod` | `^3.5.0` | مدیریت وضعیت واکنش‌گرا |
| `drift` / `drift_flutter` | `^2.35.4` / `^0.3.1` | پایگاه‌داده SQLite تایپ‌سیف (۱۲ جدول) و استریم‌های واکنش‌گرا |
| `sqlite3_flutter_libs` | `^0.6.0+eol` | کتابخانه بومی SQLite برای فلاتر |
| `shamsi_date` | `^1.1.1` | تبدیل و فرمت‌بندی تاریخ شمسی (جلالی) |
| `intl` | `^0.20.3` | فرمت‌بندی تاریخ، اعداد و محلی‌سازی |
| `flutter_local_notifications` | `22.3.3` | زمان‌بندی اعلان‌های محلی (از طریق `pub.flutter-io.cn`) |
| `timezone` | `^0.11.2` | زمان‌بندی اعلان‌ها بر اساس منطقه زمانی |
| `local_auth` | `^3.0.2` | احراز هویت بیومتریک (اثر انگشت / تشخیص چهره) |
| `file_picker` | `^13.4.1` | انتخاب فایل پشتیبان JSON برای بازیابی |
| `share_plus` | `^13.3.1` | خروجی و اشتراک‌گذاری فایل پشتیبان |
| `shared_preferences` | `^2.5.6` | ذخیره تنظیمات زبان، تم، تقویم و قفل برنامه |
| `image_picker` | `^1.2.4` | انتخاب تصویر پروفایل |
| `lucide_icons_flutter` | `^4.0.5` | مجموعه آیکون‌ها با پشتیبانی از Tree Shaking |
| `path_provider` / `path` | `^2.1.6` / `^1.9.1` | تعیین مسیر ذخیره فایل SQLite روی دستگاه |

**وابستگی‌های توسعه (Dev):** `flutter_lints` (`^6.0.0`)، `drift_dev` (`^2.35.3`)، `build_runner` (`^2.17.1`)، `flutter_launcher_icons` (`^0.14.4`)، `mocktail` (`^1.0.5`).

**فونت‌ها و فایل‌های همراه:** `assets/images/campus_life_logo.png`، `assets/fonts/BNazanin.ttf`، `assets/fonts/Inter.ttf`.

## ساختار پروژه

<div dir="ltr">

```text
CampusLife/
├── assets/
│   ├── fonts/                   # BNazanin.ttf (FA), Inter.ttf (EN)
│   └── images/                  # campus_life_logo.png
├── lib/
│   ├── core/
│   │   ├── l10n/                # app_strings.dart (bilingual FA/EN strings)
│   │   ├── theme/               # colors, radius, spacing, typography, app_theme
│   │   ├── utils/               # date_formatter, persian_utils, schedule_conflict, status_evaluator
│   │   └── widgets/             # Reusable cards, badges, pickers, PIN pad, progress bar, logo
│   ├── data/
│   │   ├── database/            # Drift schema (tables.dart), app_database(.g).dart, seed_data.dart
│   │   ├── models/              # academic_models.dart, app_preferences.dart
│   │   ├── repositories/        # academic_repository.dart
│   │   └── services/            # backup_service, notification_service, security_service
│   ├── features/
│   │   ├── auth/                # splash_screen, onboarding_screen, lock_screen
│   │   ├── calendar/            # calendar_screen.dart
│   │   ├── common/              # form_sheets, project_form_sheets, status_ui_helpers
│   │   ├── courses/             # courses_screen, course_details_screen
│   │   ├── home/                # home_screen.dart
│   │   ├── notifications/       # notifications_screen.dart
│   │   ├── profile/             # profile_screen, semester_management_screen, data_management_screen
│   │   ├── search/              # global_search_screen.dart
│   │   ├── shell/               # main_shell.dart (5-tab bottom navigation)
│   │   └── timetable/           # timetable_screen.dart
│   ├── providers/               # app_providers.dart (Riverpod)
│   └── main.dart
├── test/
│   ├── unit_domain_test.dart    # Domain logic, repository & backup/restore tests
│   └── widget_screens_test.dart # Responsive Light RTL & Dark LTR widget tests
├── android/                     # minSdk 24, Java/Kotlin 17, core library desugaring
├── ios/
├── linux/
└── pubspec.yaml
```

</div>

## پیش‌نیازها و نحوه اجرا

- **Flutter SDK** سازگار با Dart `^3.13.5`
- **Android SDK** با حداقل `minSdk = 24` و **JDK 17** (قابلیت Core Library Desugaring برای `flutter_local_notifications` فعال است)

<div dir="ltr">

```bash
git clone https://github.com/sadranosaurusrex/CampusLife.git
cd CampusLife
flutter pub get
flutter run
```

</div>

### تحلیل ایستا، تست و ساخت خروجی

<div dir="ltr">

```bash
# Static analysis
dart analyze lib test

# Run unit & widget tests
flutter test --no-pub --reporter=expanded

# Build Android release APK (currently signed with debug key)
flutter build apk --release
```

</div>

## نکات فنی

- **تنظیمات Mirror**: فایل `android/build.gradle.kts` از مخازن آینه‌ای (`maven.myket.ir`، `maven.devneeds.ir`، `maven.aliyun.com`، `storage.flutter-io.cn`) استفاده می‌کند و `pubspec.yaml` پکیج `flutter_local_notifications` را از `https://pub.flutter-io.cn` دریافت می‌کند. در صورت نیاز می‌توانید این آدرس‌ها را به مخازن اصلی تغییر دهید.
- **نام پکیج اندروید**: در `android/app/build.gradle.kts` از پیشوند حروفی (`std`) در بخش انتهایی شناسه پکیج استفاده شده تا با قوانین `AAPT2` (عدم مجاز بودن شروع بخش پکیج با عدد) سازگار باشد.
- **آیکون برنامه**: تنظیمات `flutter_launcher_icons` برای اندروید فعال و برای iOS غیرفعال است.
- **امضای نسخه Release**: خروجی Release فعلاً با کلید پیش‌فرض `debug` امضا می‌شود.

</div>

---

<p align="center">Built by <a href="https://github.com/sadranosaurusrex">@sadranosaurusrex</a></p>
