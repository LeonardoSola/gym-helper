import 'package:flutter/material.dart';
import 'package:gym_helper/l10n/strings.dart';
import 'package:gym_helper/pages/home_page.dart';
import 'package:gym_helper/services/app_preferences.dart';
import 'package:gym_helper/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await AppPreferences.load();
  runApp(RepousetApp(preferences: preferences));
}

class RepousetApp extends StatelessWidget {
  const RepousetApp({super.key, this.preferences});

  final AppPreferences? preferences;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Strings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: HomePage(preferences: preferences),
    );
  }
}
