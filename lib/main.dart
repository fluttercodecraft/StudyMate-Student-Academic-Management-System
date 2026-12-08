import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:study_mate/core/config/supabase_config.dart';
import 'package:study_mate/core/theme/app_theme.dart';
import 'package:study_mate/features/splash/splash_screen.dart';
import 'package:study_mate/navigation/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Local .env is optional: CI and hosted builds can use the safe defaults.
  try {
    await dotenv.load(fileName: '.env');
  } catch (error) {
    debugPrint('StudyMate .env not loaded; using configured defaults: $error');
  }

  await Supabase.initialize(
    url: SupabaseConfig.supabaseUrl,
    publishableKey: SupabaseConfig.supabasePublishableKey,
  );

  runApp(const StudyMateApp());
}

class StudyMateApp extends StatelessWidget {
  const StudyMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StudyMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routes: AppRoutes.routes,
      home: const SplashScreen(),
    );
  }
}
