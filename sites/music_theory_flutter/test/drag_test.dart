import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_theory/main.dart';
import 'package:music_theory/music/score.dart';
import 'package:music_theory/staff/controller.dart';
import 'package:music_theory/staff/painters.dart';

void main() {
  late StaffController controller;
  late Offset origin;

  Future<void> open(WidgetTester tester, {Size size = const Size(1200, 800)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MusicTheoryApp());
    await tester.pumpAndSettle();
    final staff = find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is MusicPainter);
    controller = (tester.widget<CustomPaint>(staff).painter! as MusicPainter).controller;
    origin = tester.getTopLeft(staff);
  }

  /// The middle of a note's first head, on the screen.
  Offset head(int id) =>
      origin + controller.sprite(controller.engraving.pieces.firstWhere((piece) => piece.note.id == id)).toAt;

  Offset source(WidgetTester tester, NoteValue value) => tester.getCenter(find.byKey(ValueKey(value)));

  Map<int, int> starts() => {for (final note in controller.score.notes) note.id: note.start};

  Future<TestGesture> drag(WidgetTester tester, Offset from, Offset to, {PointerDeviceKind kind = .mouse}) async {
    final gesture = await tester.startGesture(from, kind: kind);
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(Offset.lerp(from, to, i / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    return gesture;
  }

  const before = {0: 0, 1: 2, 2: 4, 3: 8, 4: 9, 5: 10, 6: 14};

  testWidgets('a quick drop on a note goes before it', (tester) async {
    await open(tester);
    expect(starts(), before);
    final gesture = await drag(tester, source(tester, .quarter), head(1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(starts(), {0: 0, 100: 2, 1: 4, 2: 6, 3: 10, 4: 11, 5: 12, 6: 14});
  });

  testWidgets('holding replaces', (tester) async {
    await open(tester);
    final gesture = await drag(tester, source(tester, .quarter), head(1));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.textContaining('replaces E4'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(starts(), {0: 0, 100: 2, 2: 4, 3: 8, 4: 9, 5: 10, 6: 14});
  });

  testWidgets('dropping off the staff removes, and nothing else moves', (tester) async {
    await open(tester);
    final gesture = await drag(tester, head(1), source(tester, .half));
    expect(find.text('Drop here to remove'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(starts(), {...before}..remove(1));
  });

  testWidgets('a cancelled drag puts everything back', (tester) async {
    await open(tester);
    final gesture = await drag(tester, head(1), head(5));
    expect(controller.shown, isNot(same(controller.score)));
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(starts(), before);
  });

  testWidgets('on a short phone, notes drag and the rest of the page scrolls', (tester) async {
    await open(tester, size: const Size(375, 420));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable)).position;

    var gesture = await drag(tester, head(1), head(1) + const Offset(0, -40), kind: .touch);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(scroll.pixels, 0);
    expect(starts(), before);
    expect(controller.score.note(1)!.step, greaterThan(4));

    gesture = await drag(tester, const Offset(300, 380), const Offset(300, 200), kind: .touch);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(scroll.pixels, greaterThan(100));
  });
}
