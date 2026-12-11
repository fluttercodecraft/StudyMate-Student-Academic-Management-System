
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:study_mate/core/theme/app_theme.dart';
import 'package:study_mate/features/splash/splash_screen.dart';
import 'package:study_mate/navigation/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://iabghehjetpnwfiyjedv.supabase.co',
    anonKey: 'sb_publishable_jhdLXIRlASsR9z07D-rEtQ_ZBMNgqS7',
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
