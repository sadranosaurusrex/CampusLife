import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

@immutable
class StudentProfileData {
  const StudentProfileData({
    required this.fullName,
    required this.studentId,
    required this.faculty,
    required this.major,
    this.avatarPath,
  });

  final String fullName;
  final String studentId;
  final String faculty;
  final String major;
  final String? avatarPath;

  static const defaultFa = StudentProfileData(
    fullName: 'صدرا محمدی',
    studentId: '۴۰۳۱۰۶۶۶۸',
    faculty: 'دانشکده مهندسی کامپیوتر',
    major: 'مهندسی کامپیوتر',
  );

  static const defaultEn = StudentProfileData(
    fullName: 'Sadra Mohammadi',
    studentId: '403106668',
    faculty: 'Computer Engineering Dept.',
    major: 'Computer Engineering',
  );

  StudentProfileData copyWith({
    String? fullName,
    String? studentId,
    String? faculty,
    String? major,
    String? avatarPath,
    bool clearAvatar = false,
  }) {
    return StudentProfileData(
      fullName: fullName ?? this.fullName,
      studentId: studentId ?? this.studentId,
      faculty: faculty ?? this.faculty,
      major: major ?? this.major,
      avatarPath: clearAvatar ? null : (avatarPath ?? this.avatarPath),
    );
  }

  Map<String, dynamic> toJson() => {
        'full_name': fullName,
        'student_id': studentId,
        'faculty': faculty,
        'major': major,
        'avatar_path': avatarPath,
      };

  factory StudentProfileData.fromJson(Map<String, dynamic> json) {
    return StudentProfileData(
      fullName: (json['full_name'] as String?) ?? StudentProfileData.defaultFa.fullName,
      studentId: (json['student_id'] as String?) ?? '',
      faculty: (json['faculty'] as String?) ?? '',
      major: (json['major'] as String?) ?? '',
      avatarPath: json['avatar_path'] as String?,
    );
  }
}

@immutable
class AppSettingsState {
  const AppSettingsState({
    this.onboardingCompleted = false,
    this.themeMode = ThemeMode.light,
    this.languageCode = 'fa',
    this.useJalaliCalendar = true,
    this.weekStartDay = DateTime.saturday,
    this.defaultReminderMinutes = 30,
    this.pinEnabled = false,
    this.pinCode = '',
    this.biometricEnabled = false,
    this.isLocked = false,
    this.profile = StudentProfileData.defaultFa,
  });

  final bool onboardingCompleted;
  final ThemeMode themeMode;
  final String languageCode; // 'fa' or 'en'
  final bool useJalaliCalendar;
  final int weekStartDay; // 6=Sat, 1=Mon
  final int defaultReminderMinutes;
  final bool pinEnabled;
  final String pinCode;
  final bool biometricEnabled;
  final bool isLocked;
  final StudentProfileData profile;

  bool get isPersian => languageCode == 'fa';

  AppSettingsState copyWith({
    bool? onboardingCompleted,
    ThemeMode? themeMode,
    String? languageCode,
    bool? useJalaliCalendar,
    int? weekStartDay,
    int? defaultReminderMinutes,
    bool? pinEnabled,
    String? pinCode,
    bool? biometricEnabled,
    bool? isLocked,
    StudentProfileData? profile,
  }) {
    return AppSettingsState(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      themeMode: themeMode ?? this.themeMode,
      languageCode: languageCode ?? this.languageCode,
      useJalaliCalendar: useJalaliCalendar ?? this.useJalaliCalendar,
      weekStartDay: weekStartDay ?? this.weekStartDay,
      defaultReminderMinutes:
          defaultReminderMinutes ?? this.defaultReminderMinutes,
      pinEnabled: pinEnabled ?? this.pinEnabled,
      pinCode: pinCode ?? this.pinCode,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      isLocked: isLocked ?? this.isLocked,
      profile: profile ?? this.profile,
    );
  }
}

class AppPreferencesRepository {
  AppPreferencesRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _kOnboarding = 'cl_onboarding_done';
  static const _kThemeMode = 'cl_theme_mode';
  static const _kLanguage = 'cl_language_code';
  static const _kJalali = 'cl_use_jalali';
  static const _kWeekStart = 'cl_week_start';
  static const _kLeadMinutes = 'cl_reminder_minutes';
  static const _kPinEnabled = 'cl_pin_enabled';
  static const _kPinCode = 'cl_pin_code';
  static const _kBiometric = 'cl_biometric';
  static const _kProfile = 'cl_profile_json';

  AppSettingsState load() {
    final themeIndex = _prefs.getInt(_kThemeMode);
    final themeMode = switch (themeIndex) {
      1 => ThemeMode.light,
      2 => ThemeMode.dark,
      _ => ThemeMode.light,
    };
    final parsedTheme = themeIndex == 0 ? ThemeMode.system : themeMode;
    final lang = _prefs.getString(_kLanguage) ?? 'fa';
    final pinEnabled = _prefs.getBool(_kPinEnabled) ?? false;
    final pinCode = _prefs.getString(_kPinCode) ?? '';
    final profileRaw = _prefs.getString(_kProfile);
    StudentProfileData profile =
        lang == 'fa' ? StudentProfileData.defaultFa : StudentProfileData.defaultEn;
    if (profileRaw != null && profileRaw.isNotEmpty) {
      try {
        profile = StudentProfileData.fromJson(
          jsonDecode(profileRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    return AppSettingsState(
      onboardingCompleted: _prefs.getBool(_kOnboarding) ?? false,
      themeMode: parsedTheme,
      languageCode: lang,
      useJalaliCalendar: _prefs.getBool(_kJalali) ?? (lang == 'fa'),
      weekStartDay:
          _prefs.getInt(_kWeekStart) ?? (lang == 'fa' ? DateTime.saturday : DateTime.monday),
      defaultReminderMinutes: _prefs.getInt(_kLeadMinutes) ?? 30,
      pinEnabled: pinEnabled && pinCode.length == 4,
      pinCode: pinCode,
      biometricEnabled: _prefs.getBool(_kBiometric) ?? false,
      isLocked: pinEnabled && pinCode.length == 4,
      profile: profile,
    );
  }

  Future<void> saveSettings(AppSettingsState state) async {
    final themeInt = switch (state.themeMode) {
      ThemeMode.system => 0,
      ThemeMode.light => 1,
      ThemeMode.dark => 2,
    };
    await Future.wait([
      _prefs.setBool(_kOnboarding, state.onboardingCompleted),
      _prefs.setInt(_kThemeMode, themeInt),
      _prefs.setString(_kLanguage, state.languageCode),
      _prefs.setBool(_kJalali, state.useJalaliCalendar),
      _prefs.setInt(_kWeekStart, state.weekStartDay),
      _prefs.setInt(_kLeadMinutes, state.defaultReminderMinutes),
      _prefs.setBool(_kPinEnabled, state.pinEnabled),
      _prefs.setString(_kPinCode, state.pinCode),
      _prefs.setBool(_kBiometric, state.biometricEnabled),
      _prefs.setString(_kProfile, jsonEncode(state.profile.toJson())),
    ]);
  }
}
