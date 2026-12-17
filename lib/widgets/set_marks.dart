import 'package:material_ui/material_ui.dart';

/// The sets of the current exercise drawn like the segments of the Repouset
/// symbol: one filled mark per set done and an outlined one for the set in
/// progress or coming next.
///
/// Past [maxMarks] sets the marks would not fit on a watch, so only the
/// outlined mark is shown next to the count.
class SetMarks extends StatelessWidget {
  const SetMarks({
    super.key,
    required this.done,
    required this.color,
    this.markWidth = 16,
  });

  static const int maxMarks = 6;

  final int done;
  final Color color;
  final double markWidth;

  @override
  Widget build(BuildContext context) {
    final height = markWidth / 2;
    final gap = markWidth * 0.38;
    Widget mark({required bool filled}) => Container(
      width: markWidth,
      height: height,
      margin: EdgeInsets.symmetric(horizontal: gap / 2),
      decoration: BoxDecoration(
        color: filled ? color : null,
        border: filled ? null : Border.all(color: color, width: height * 0.26),
        borderRadius: BorderRadius.circular(height * 0.3),
      ),
    );

    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (done <= maxMarks)
            for (var i = 0; i < done; i++) mark(filled: true)
          else ...[
            Text(
              '$done ×',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: markWidth * 0.8,
                height: 1,
              ),
            ),
            SizedBox(width: gap),
            mark(filled: true),
          ],
          mark(filled: false),
        ],
      ),
    );
  }
}
