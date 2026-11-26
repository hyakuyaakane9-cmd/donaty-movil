import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/deep_links/deep_link_service.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/location/collector_location_tracking_service.dart';
import 'package:donaty_movil/core/navigation/app_navigator.dart';
import 'package:donaty_movil/core/notifications/push_notification_service.dart';
import 'package:donaty_movil/core/session/session_activity_service.dart';
import 'package:donaty_movil/core/session/session_startup.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/widgets/offline_status_banner.dart';
import 'package:donaty_movil/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await dotenv.load(fileName: '.env');
  await initDependencies();
  await sl<SessionActivityService>().start();
  await configureCollectorLocationBackgroundService();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final DeepLinkService _deepLinks = DeepLinkService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_deepLinks.init());
      unawaited(_initializeNotifications());
    });
  }

  Future<void> _initializeNotifications() async {
    try {
      await sl<PushNotificationService>().initialize();
    } catch (error, stackTrace) {
      debugPrint('No se pudieron inicializar las notificaciones: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  @override
  void dispose() {
    _deepLinks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Donaty',
      debugShowCheckedModeBanner: false,
      navigatorKey: appNavigatorKey,
      theme: ThemeData(
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF2B3440),
          onPrimary: Color(0xFFF2F4F7),
          secondary: Color(0xFF566575),
          onSecondary: Color(0xFFF2F4F7),
          surface: Color(0xFFF2F4F7),
          onSurface: Color(0xFF2B3440),
          outline: Color(0xFF9AA6B2),
          surfaceTint: Color(0xFF566575),
          error: Color(0xFFBA1A1A),
        ),
        scaffoldBackgroundColor: CampaignColors.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF2F4F7),
          foregroundColor: Color(0xFF2B3440),
          surfaceTintColor: Colors.transparent,
        ),
        useMaterial3: true,
      ),
      home: const SessionStartup(),
      builder: (context, child) => SessionActivityHost(
        activityService: sl<SessionActivityService>(),
        child: OfflineStatusBanner(
          client: sl<DioClient>(),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
