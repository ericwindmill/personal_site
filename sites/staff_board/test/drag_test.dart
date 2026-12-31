import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_board/content/content.dart';
import 'package:staff_board/look/art.dart';
import 'package:staff_board/main.dart';
import 'package:staff_board/music/score.dart';
import 'package:staff_board/saved/saved.dart';
import 'package:staff_board/staff/controller.dart';
import 'package:staff_board/staff/painters.dart';
import 'package:staff_board/tutorial/vignette.dart';

import 'fake_sound.dart';

void main() {
  setUpAll(() => (FontLoader('Jersey 15')..addFont(rootBundle.load('fonts/Jersey15-Regular.woff2'))).load());

  late Art art;
  late FakeSound sound;
  late StaffController controller;
  late Offset origin;

  Future<void> open(WidgetTester tester, {Size size = const Size(1200, 800)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = '/free-play';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    art = (await tester.runAsync(Art.load))!;
    final content = (await tester.runAsync(() => Content.load(rootBundle)))!;
    await tester.pumpWidget(
      MusicTheoryApp(
        content: content,
        art: art,
        sound: sound = FakeSound(),
        saved: Memory()..add('tutorial', Vignette.values.map((vignette) => vignette.name)),
      ),
    );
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
    expect(find.textContaining('replaces E.'), findsOneWidget);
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

  testWidgets('a note plays when it lands, and when it is tapped', (tester) async {
    await open(tester);
    final gesture = await drag(tester, source(tester, .quarter), head(1));
    expect(sound.notes, isEmpty);
    await gesture.up();
    await tester.pumpAndSettle();
    await tester.tapAt(head(0));
    expect(sound.notes, [64, 60]);

    final removing = await drag(tester, head(0), source(tester, .half));
    await removing.up();
    await tester.pumpAndSettle();
    expect(sound.notes, hasLength(2));
  });

  testWidgets('playing follows the audio clock to the end of the last bar', (tester) async {
    await open(tester);
    await tester.tap(find.text('Play'));
    await tester.pump();
    expect(sound.line!.first, (midi: 60, at: Duration.zero, length: const Duration(microseconds: 666667)));
    expect(sound.line!.last.at, const Duration(microseconds: 4666667));

    for (var i = 1; i <= 60; i++) {
      sound.position = Duration(milliseconds: i * 50);
      await tester.pump(const Duration(milliseconds: 50));
    }
    // Three seconds is four and a half beats.
    expect(controller.playhead, closeTo(9, .3));
    // Three bars of four beats take eight seconds.
    sound.position = const Duration(milliseconds: 8010);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(controller.isPlaying, isFalse);
    expect(find.text('Play'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('the star names the note in the hand', (tester) async {
    await open(tester);
    // From G, on the second line, up to the middle one.
    final gesture = await drag(tester, head(2), head(2) - Offset(0, controller.layout.space));
    expect(find.textContaining('That’s B, on the middle line.'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('the star follows the music and flies home', (tester) async {
    await open(tester);
    expect(controller.flight, isNull);
    await tester.tap(find.text('Play'));
    for (var i = 1; i <= 60; i++) {
      sound.position = Duration(milliseconds: i * 16);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(controller.flight!.at.dx, closeTo(controller.layout.xAt(controller.playhead!), 12));
    expect(controller.flight!.at.dy, lessThan(controller.layout.y(8, 0)));
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(controller.flight, isNull);
  });

  testWidgets('picking up a note stops the music', (tester) async {
    await open(tester);
    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 100));
    final gesture = await tester.startGesture(head(1));
    expect(controller.isPlaying, isFalse);
    expect(sound.line, isNull);
    await gesture.up();
    await tester.pumpAndSettle();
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
    await open(tester, size: const Size(375, 500));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable)).position;

    var gesture = await drag(tester, head(1), head(1) + const Offset(0, -40), kind: .touch);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(scroll.pixels, 0);
    expect(starts(), before);
    expect(controller.score.note(1)!.step, greaterThan(4));

    gesture = await drag(tester, const Offset(300, 450), const Offset(300, 270), kind: .touch);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(scroll.pixels, greaterThan(50));
  });

  for (final (size, space) in const [
    (Size(390, 664), 12),
    (Size(390, 844), 14),
    (Size(844, 340), 14),
    (Size(740, 300), 12),
    (Size(568, 270), 10),
  ]) {
    testWidgets('everything fits on a phone of ${size.width} by ${size.height}', (tester) async {
      await open(tester, size: size);
      expect(tester.state<ScrollableState>(find.byType(Scrollable)).position.maxScrollExtent, 0);
      expect(controller.layout.space, space);
    });
  }

  testWidgets('a note shows its name in the hand, and for a moment after', (tester) async {
    await open(tester);
    expect(controller.named, isNull);
    // From G, on the second line, up to the middle one.
    final gesture = await drag(tester, head(2), head(2) - Offset(0, controller.layout.space));
    expect(controller.named!.pitch.step, 4);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 100));
    expect(controller.named!.pitch.step, 4);
    await tester.pumpAndSettle();
    expect(controller.named, isNull);

    final removing = await drag(tester, head(2), source(tester, .half));
    expect(controller.named, isNull);
    await removing.up();
    await tester.pumpAndSettle();
  });
}
