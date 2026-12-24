# Music theory

A staff to play with: drag notes on, off and around, and the bars rebalance. Built in Flutter, unlike the rest of the
site, because it is meant to grow into a learning app for phones as well. It has no design or keyboard support yet.

- `lib/music/`: the notes and the rules, with no idea of a screen.
- `lib/staff/layout.dart`: turns times and pitches into places on the screen, and back.
- `lib/staff/controller.dart`: the drag in progress, and the springs that move the notes.
- `lib/staff/painters.dart`: the drawing.
- `lib/sound/`: playing notes at exact times. Only the web makes sound so far.
- `lib/staff/grab.dart`: lets notes be dragged without scrolling the page.

## Run it

    flutter run -d chrome

## Build it

    flutter build web --no-web-resources-cdn

The flag bundles the drawing engine with the app. Without it, it is loaded from Google when the page opens.
