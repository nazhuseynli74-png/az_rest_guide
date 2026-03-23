import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'src/app/app_providers.dart';
import 'src/app/app_router.dart';
import 'src/localization/app_localizations.dart';
import 'src/notifications/notification_service.dart';
import 'src/theme/app_design_system.dart';
import 'src/utils/app_error_reporter.dart';
import 'firebase_options.dart';

ThemeData _buildTheme(Brightness brightness) {
  final baseTheme = AppDesignSystem.theme(brightness);
  return baseTheme.copyWith(
    textTheme: GoogleFonts.manropeTextTheme(
      baseTheme.textTheme,
    ).copyWith(
      displaySmall: GoogleFonts.dmSerifDisplay(
        textStyle: baseTheme.textTheme.displaySmall,
      ),
      headlineMedium: GoogleFonts.dmSerifDisplay(
        textStyle: baseTheme.textTheme.headlineMedium,
      ),
      titleLarge: GoogleFonts.dmSerifDisplay(
        textStyle: baseTheme.textTheme.titleLarge,
      ),
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AppErrorReporter.instance.record(
      details.exception,
      details.stack ?? StackTrace.current,
      source: 'flutter_error',
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppErrorReporter.instance.record(error, stack, source: 'platform_error');
    return true;
  };
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await NotificationService.instance.initialize();
  runApp(const ProviderScope(child: AzRestGuideApp()));
}

class AzRestGuideApp extends ConsumerWidget {
  const AzRestGuideApp({super.key});

  static final ThemeData _lightTheme = _buildTheme(Brightness.light);

  static final ThemeData _darkTheme = _buildTheme(Brightness.dark);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocale = ref.watch(localeControllerProvider);
    final themeMode = ref.watch(themeModeControllerProvider);
    final accessibility = ref.watch(accessibilityControllerProvider);
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: AppLocalizations.appTitle(appLocale),
      debugShowCheckedModeBanner: false,
      theme: _lightTheme,
      darkTheme: _darkTheme,
      themeMode: themeMode,
      locale: appLocale,
      routerConfig: router,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        AppLocalizations.delegate,
      ],
      localeResolutionCallback: (deviceLocale, supportedLocales) {
        if (deviceLocale == null) return appLocale;
        return supportedLocales.firstWhere(
          (supported) => supported.languageCode == deviceLocale.languageCode,
          orElse: () => supportedLocales.first,
        );
      },
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        final safeScale = accessibility.textScale.clamp(1.0, 1.4).toDouble();
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(safeScale),
            highContrast: accessibility.highContrast,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
