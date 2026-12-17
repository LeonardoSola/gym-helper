import 'package:material_ui/material_ui.dart';
import 'package:repouset/l10n/strings.dart';
import 'package:repouset/pages/home_page.dart';
import 'package:repouset/services/app_preferences.dart';
import 'package:repouset/theme/app_theme.dart';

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
