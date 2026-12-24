# Music theory, in Flutter

The playable staff from `sites/music_theory`, rebuilt in Flutter to compare the two. It behaves the same, and like that
one it has no design, sound or keyboard support yet.

- `lib/music/`: the notes and the rules, with no idea of a screen. The same files as in the Jaspr version.
- `lib/staff/layout.dart`: turns times and pitches into places on the screen, and back. Also the same.
- `lib/staff/controller.dart`: the drag in progress, and the springs that move the notes.
- `lib/staff/painters.dart`: the drawing.
- `lib/staff/grab.dart`: lets notes be dragged without scrolling the page.

## Run it

    flutter run -d chrome

## Build it

    flutter build web --no-web-resources-cdn

The flag bundles the drawing engine with the app. Without it, it is loaded from Google when the page opens.
