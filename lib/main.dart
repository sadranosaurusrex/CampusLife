import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme/app_theme.dart';
import 'data/services/notification_service.dart';
import 'features/auth/lock_screen.dart';
import 'features/auth/onboarding_screen.dart';
import 'features/auth/splash_screen.dart';
import 'features/shell/main_shell.dart';
import 'providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();

  final prefs = await SharedPreferences.getInstance();
  final notifications = LocalNotificationService();
  await notifications.initialize();

  String? dbPath;
  if (!kIsWeb) {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      dbPath = p.join(docsDir.path, 'campus_life_db.sqlite');
    } catch (_) {}
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        notificationServiceProvider.overrideWithValue(notifications),
        dbPathProvider.overrideWithValue(dbPath),
      ],
      child: const CampusLifeApp(),
    ),
  );
}

class CampusLifeApp extends ConsumerStatefulWidget {
  const CampusLifeApp({super.key, this.skipSplash = false});

  final bool skipSplash;

  @override
  ConsumerState<CampusLifeApp> createState() => _CampusLifeAppState();
}

class _CampusLifeAppState extends ConsumerState<CampusLifeApp> {
  late bool _showSplash;

  @override
  void initState() {
    super.initState();
    _showSplash = !widget.skipSplash;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final isPersian = settings.isPersian;

    Widget home;
    if (_showSplash) {
      home = SplashScreen(
        onFinished: () {
          if (mounted) setState(() => _showSplash = false);
        },
      );
    } else if (!settings.onboardingCompleted) {
      home = const OnboardingScreen();
    } else if (settings.pinEnabled && settings.isLocked) {
      home = const LockScreen();
    } else {
      home = const MainShell();
    }

    return MaterialApp(
      title: 'CampusLife',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.light(isPersian: isPersian),
      darkTheme: AppTheme.dark(isPersian: isPersian),
      locale: locale,
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: isPersian ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: home,
    );
  }
}
