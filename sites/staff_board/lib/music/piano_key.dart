import 'score.dart';

/// A key of the piano. White keys have the same steps as the lines and spaces of a staff, and a black key has the step
/// of the white one on its left.
typedef PianoKey = ({int step, bool isBlack});

/// Whether there is a black key between a white one and the next.
bool hasBlackAfter(int step) => !const ['E', 'B'].contains(pitchName(step)[0]);

int keyPitch(PianoKey key) => midiPitch(key.step) + (key.isBlack ? 1 : 0);

/// The key for a pitch. That can be a white one for a sharp or a flat too, such as for E sharp.
PianoKey keyOf(Pitch pitch) => switch (pitch) {
  (:final step, alter: 0) => (step: step, isBlack: false),
  (:final step, alter: > 0) => hasBlackAfter(step) ? (step: step, isBlack: true) : (step: step + 1, isBlack: false),
  (:final step, alter: _) => (step: step - 1, isBlack: hasBlackAfter(step - 1)),
};

/// All keys from one white key to another, from left to right.
List<PianoKey> keysBetween(int from, int to) => [
  for (var step = from; step <= to; step++) ...[
    (step: step, isBlack: false),
    // A black key at the end would be cut off.
    if (step < to && hasBlackAfter(step)) (step: step, isBlack: true),
  ],
];
