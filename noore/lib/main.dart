

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/welcome_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://bqdfzlcvxnllayzsrimy.supabase.co',
    publishableKey: 'sb_publishable_ay0Igp0HXRQD7ySZLx1BTg_vASZXGoO',
  );

  runApp(const NooreApp());
}

class NooreApp extends StatelessWidget {
  const NooreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Nooré',
      theme: AppTheme.lightTheme,
      home: const WelcomeScreen(),
    );
  }
}