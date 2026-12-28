import 'package:material_ui/material_ui.dart';

import '../look/art.dart';
import '../look/box.dart';
import '../look/colors.dart';
import '../staff/painters.dart';
import 'lessons.dart';

/// The way to everything: the lessons, and the free staff.
class StartPage extends StatelessWidget {
  const StartPage({required this.art, required this.done, super.key});

  final Art art;

  /// The ids of the lessons that were finished since the app was opened.
  final Set<String> done;

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.widthOf(context) < 600;
    void open(String route) => Navigator.of(context).pushNamed(route);
    // The first lesson that is left stands out.
    final next = lessons.where((lesson) => !done.contains(lesson.id)).firstOrNull;
    return LayoutBuilder(
      builder: (_, constraints) => SingleChildScrollView(
        child: CustomPaint(
          painter: SkyPainter(art, () => .zero),
          child: Container(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            alignment: .topCenter,
            child: SafeArea(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 640),
                padding: isSmall ? const .fromLTRB(14, 18, 14, 60) : const .fromLTRB(24, 56, 24, 120),
                child: Column(
                  crossAxisAlignment: .stretch,
                  spacing: isSmall ? 10 : 14,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            headingLevel: 1,
                            child: Text(
                              'Staff Board',
                              style: TextStyle(fontSize: isSmall ? 48 : 72, height: 1, color: cream),
                            ),
                          ),
                        ),
                        CustomPaint(
                          size: isSmall ? const Size(94, 78) : const Size(162, 134),
                          painter: _StarPainter(art, isSmall: isSmall),
                        ),
                      ],
                    ),
                    for (final (index, lesson) in lessons.indexed)
                      _Entry(
                        mark: '${index + 1}',
                        title: lesson.title,
                        about: lesson.about,
                        isDone: done.contains(lesson.id),
                        isNext: lesson == next,
                        isSmall: isSmall,
                        onPressed: () => open(lesson.route),
                      ),
                    SizedBox(height: isSmall ? 4 : 10),
                    _Entry(
                      title: 'Free play',
                      about: 'A staff to fill with your own notes',
                      isNext: next == null,
                      isSmall: isSmall,
                      onPressed: () => open('/staff'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({
    required this.title,
    required this.about,
    required this.isNext,
    required this.isSmall,
    required this.onPressed,
    this.mark,
    this.isDone = false,
  });

  final String? mark;
  final String title;
  final String about;
  final bool isDone;
  final bool isNext;
  final bool isSmall;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ink = isNext ? darkInk : cream;
    return PixelButton(
      title,
      colors: isNext ? goldBox : noteBox,
      onPressed: onPressed,
      isCard: true,
      picture: Padding(
        padding: .fromLTRB(4, isSmall ? 12 : 16, 4, isSmall ? 12 : 16),
        child: Row(
          spacing: 18,
          children: [
            if (mark case final mark?)
              Text(
                mark,
                style: TextStyle(fontSize: isSmall ? 40 : 52, height: 1, color: isNext ? darkInk : restColor),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 3,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: isSmall ? 26 : 32, height: 1, color: ink),
                  ),
                  Text(
                    about,
                    style: TextStyle(fontSize: isSmall ? 18 : 22, height: 1.05, color: isNext ? darkInk : soft),
                  ),
                ],
              ),
            ),
            if (isDone)
              Text(
                'Done',
                style: TextStyle(fontSize: isSmall ? 20 : 24, height: 1, color: gold),
              ),
          ],
        ),
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.art, {required this.isSmall});

  final Art art;
  final bool isSmall;

  @override
  void paint(Canvas canvas, Size size) =>
      art.draw(canvas, isSmall ? 'teach.5' : 'teach.9', size.center(Offset(0, size.height * .09)));

  @override
  bool shouldRepaint(_StarPainter oldDelegate) => oldDelegate.isSmall != isSmall;
}
