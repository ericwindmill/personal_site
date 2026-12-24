# Music theory

A staff to play with: drag notes on, off and around, and the bars rebalance. This is a rough first version, made to find
out whether dragging feels good. It has no design, sound or keyboard support yet.

- `lib/music/`: the notes and the rules, with no idea of a screen. `score.dart` has the edits, `landing.dart` decides
  what a drop does, and `engraving.dart` works out rests, ties and beams.
- `lib/staff/layout.dart`: turns times and pitches into places on the screen, and back.
- `lib/staff/sandbox.dart`: the dragging and drawing.

## Run it

    dart pub get
    dart run jaspr_cli:jaspr serve

Then open http://localhost:8080.
