import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:gym_helper/l10n/strings.dart';
import 'package:gym_helper/pages/session_page.dart';
import 'package:gym_helper/services/app_preferences.dart';
import 'package:gym_helper/theme/app_theme.dart';
import 'package:gym_helper/theme/form_factor.dart';
import 'package:gym_helper/widgets/watch_scaffold.dart';

/// Lets the user pick a custom rest time on a single wheel, from 10 seconds
/// to 5 minutes in steps of 5 seconds.
class RestPickerPage extends StatefulWidget {
  const RestPickerPage({
    super.key,
    this.initialRest = const Duration(seconds: 60),
    this.preferences,
  });

  final Duration initialRest;
  final AppPreferences? preferences;

  static const Duration min = Duration(seconds: 10);
  static const Duration max = Duration(minutes: 5);
  static const Duration step = Duration(seconds: 5);

  /// Every value the wheel offers, shortest first.
  static final List<Duration> values = [
    for (var s = min.inSeconds; s <= max.inSeconds; s += step.inSeconds)
      Duration(seconds: s),
  ];

  /// Index of the wheel value closest to [rest].
  static int indexOf(Duration rest) {
    final clamped = rest < min ? min : (rest > max ? max : rest);
    final steps = (clamped - min).inSeconds / step.inSeconds;
    return steps.round();
  }

  @override
  State<RestPickerPage> createState() => _RestPickerPageState();
}

class _RestPickerPageState extends State<RestPickerPage> {
  late int _index;
  late final FixedExtentScrollController _controller;

  Duration get _rest => RestPickerPage.values[_index];

  @override
  void initState() {
    super.initState();
    _index = RestPickerPage.indexOf(widget.initialRest);
    _controller = FixedExtentScrollController(initialItem: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final rest = _rest;
    await widget.preferences?.setLastRest(rest);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            SessionPage(restDuration: rest, preferences: widget.preferences),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWatch = FormFactor.isWatch(context);

    return WatchScaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          final itemExtent = isWatch ? (side * 0.2).clamp(36.0, 56.0) : 64.0;
          final digitStyle = AppTheme.timerStyle(
            itemExtent * 0.8,
          ).copyWith(color: AppTheme.chalk, letterSpacing: 0);

          return Center(
            child: SizedBox(
              width: isWatch ? side * 0.7 : 320,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isWatch) SizedBox(height: side * 0.1),
                  Text(
                    Strings.pickerTitle,
                    style: AppTheme.labelStyle(
                      isWatch ? (side * 0.05).clamp(10.0, 13.0) : 14,
                      AppTheme.grey,
                    ),
                  ),
                  SizedBox(
                    height: itemExtent * (isWatch ? 2.4 : 4),
                    child: Semantics(
                      label: Strings.pickerTitle,
                      value: Strings.spokenDuration(_rest),
                      child: CupertinoPicker(
                        key: const Key('rest-picker-wheel'),
                        scrollController: _controller,
                        itemExtent: itemExtent,
                        squeeze: 1.1,
                        selectionOverlay: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.orange.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onSelectedItemChanged: (index) =>
                            setState(() => _index = index),
                        children: [
                          for (final value in RestPickerPage.values)
                            Center(
                              child: Text(
                                Strings.shortDuration(value),
                                style: digitStyle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: isWatch ? side * 0.03 : 24),
                  Semantics(
                    button: true,
                    label: Strings.startWith(_rest),
                    excludeSemantics: true,
                    child: FilledButton(
                      key: const Key('rest-picker-start'),
                      onPressed: _start,
                      style: FilledButton.styleFrom(
                        minimumSize: Size(
                          isWatch ? 96 : 200,
                          isWatch ? 44 : 56,
                        ),
                        textStyle: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                      ),
                      child: const Text(Strings.start),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
