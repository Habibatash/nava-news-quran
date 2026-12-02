import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app_config.dart';
import 'app/app_controller.dart';
import 'app/app_theme.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Android uses google-services.json; iOS uses GoogleService-Info.plist.
  // If either platform has not received its Firebase configuration yet, the
  // rest of NAVA still starts normally and the notification switch stays off.
  if (Platform.isAndroid || Platform.isIOS) {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(
        navaFirebaseMessagingBackgroundHandler,
      );
      await NotificationService.initialize();
    } catch (_) {
      // News and Quran remain usable when notification setup is unavailable.
    }
  }

  final controller = AppController();
  await controller.load();

  final credentialIssue = AppConfig.validateCredentials(
    url: AppConfig.supabaseUrl,
    key: AppConfig.supabaseAnonKey,
  );

  if (credentialIssue != null) {
    AppConfig.supabaseStartupIssue = credentialIssue;
  } else {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
      );
      Supabase.instance.client.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.passwordRecovery) {
          AppConfig.passwordRecoveryPending = true;
        }
      });
      AppConfig.supabaseInitialized = true;
      AppConfig.supabaseStartupIssue = null;
    } catch (error) {
      // Keep startup available, but surface a safe diagnostic without printing
      // the URL or publishable key into the UI or logs.
      AppConfig.supabaseInitialized = false;
      AppConfig.supabaseStartupIssue =
          'backend_init_failed:${error.runtimeType}';
    }
  }

  runApp(NavaApp(controller: controller));
}

class NavaApp extends StatelessWidget {
  const NavaApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'NAVA',
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.themeMode,
          locale: controller.locale,
          supportedLocales: const [
            Locale('ps'),
            Locale('fa'),
            Locale('en'),
            Locale('ar'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            final language = controller.languageCode;
            final isRtl = const {'ps', 'fa', 'ar'}.contains(language);
            return Directionality(
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: SplashScreen(controller: controller),
        );
      },
    );
  }
}
