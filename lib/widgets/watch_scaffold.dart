import 'package:material_ui/material_ui.dart';
import 'package:repouset/theme/form_factor.dart';
import 'package:repouset/widgets/top_clock.dart';

/// Base layout for every screen: black background, safe area and, on a
/// watch, the current time at the top as is conventional on Wear OS. Phones
/// already show the time in the status bar.
class WatchScaffold extends StatelessWidget {
  const WatchScaffold({
    super.key,
    required this.body,
    this.backgroundColor,
    this.clockColor,
  });

  final Widget body;
  final Color? backgroundColor;
  final Color? clockColor;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(child: body),
          if (FormFactor.isWatch(context))
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: TopClock(color: clockColor),
              ),
            ),
        ],
      ),
    );
  }
}
