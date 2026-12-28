import 'package:material_ui/material_ui.dart';

import '../content/words.dart';
import 'box.dart';

/// Higher and Lower, for people who can't drag a note, or would rather not.
class MoveButtons extends StatelessWidget {
  const MoveButtons(this.words, {required this.onMove, this.pressed, super.key});

  final Words words;

  /// Gets 1 for higher and -1 for lower. Null when nothing can be moved.
  final ValueChanged<int>? onMove;

  /// The one that looks pressed.
  final int? pressed;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: .min,
    spacing: 10,
    children: [
      for (final (label, rows, steps) in [
        (words('higher'), const ['...#...', '..###..', '.#####.', '#######'], 1),
        (words('lower'), const ['#######', '.#####.', '..###..', '...#...'], -1),
      ])
        SizedBox(
          key: ValueKey(steps),
          width: 68,
          height: 58,
          child: PixelButton(
            label,
            isCard: true,
            fontSize: 20,
            colors: pressed == steps ? pickedBox : quietBox,
            onPressed: onMove == null ? null : () => onMove!(steps),
            picture: Column(
              mainAxisSize: .min,
              spacing: 4,
              children: [
                if (steps > 0) PixelPicture(rows),
                Text(label, maxLines: 1, softWrap: false),
                if (steps < 0) PixelPicture(rows),
              ],
            ),
          ),
        ),
    ],
  );
}
