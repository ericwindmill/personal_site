import 'score.dart';

/// One written symbol of a note. A note that has a tie or crosses a bar line has several, tied together.
class Piece {
  const Piece({
    required this.note,
    required this.index,
    required this.start,
    required this.value,
    required this.isLast,
  });

  final Note note;
  final int index;
  final int start;
  final NoteValue value;

  /// Whether nothing is tied on after it.
  final bool isLast;

  String get key => '${note.id}/$index';
}

class Rest {
  const Rest({required this.start, required this.value, this.clef = .treble, this.isWholeBar = false});

  final int start;
  final NoteValue value;

  /// The staff that it is on.
  final Clef clef;

  /// An empty bar is written as a whole rest in its middle, whatever the time signature.
  final bool isWholeBar;
}

/// A [Score] as it is written down: split at the bar lines, with rests and beams.
class Engraving {
  Engraving(this.score, {this.hasBars = true}) {
    for (final note in score.notes) {
      pieces.addAll(_split(note));
    }
    _addSigns();
    for (final clef in score.clefs) {
      _addRests(clef);
      _addBeams([...pieces.where((piece) => piece.note.clef == clef)]);
    }
  }

  final Score score;

  /// Without bars, there is nothing to split notes at.
  final bool hasBars;

  final List<Piece> pieces = [];
  final List<Rest> rests = [];

  /// The signs in front of notes, by the note's id.
  final Map<int, Sign> signs = {};

  /// Pairs of eighths that share a beat.
  final List<(Piece, Piece)> beams = [];

  Iterable<Piece> _split(Note note) {
    final perBar = score.meter.ticks;
    final parts = <(int, NoteValue)>[];
    var at = note.start;
    for (final value in [note.value, ?note.tiedTo]) {
      if (!hasBars) {
        parts.add((at, value));
        at += value.ticks;
        continue;
      }
      final end = at + value.ticks;
      while (at < end) {
        final barEnd = (at ~/ perBar + 1) * perBar;
        var length = (end < barEnd ? end : barEnd) - at;
        // Five and seven eighths have no symbol. The lone eighth goes on the side that keeps the rest on the beat.
        if (NoteValue.ofLength(length) == null) length = at.isOdd ? 1 : length - 1;
        parts.add((at, NoteValue.ofLength(length)!));
        at += length;
      }
    }
    return [
      for (final (index, (start, value)) in parts.indexed)
        Piece(note: note, index: index, start: start, value: value, isLast: index == parts.length - 1),
    ];
  }

  /// Notes only need a sign when they differ from the key signature, or from the last sign before them. A sharp or a flat lasts until the end of its bar, for its own line or space. Without bars, nothing shows how long
  /// that is, so every sharp and flat that isn't in the key signature has a sign of its own.
  void _addSigns() {
    final last = <(int bar, Clef, int step), int>{};
    for (final note in score.notes) {
      final spot = (hasBars ? note.start ~/ score.meter.ticks : 0, note.clef, note.step);
      final inKey = score.key.alterOf(note.step);
      final isOwn = !hasBars && note.alter != 0 && note.alter != inKey;
      if (note.alter != (last[spot] ?? inKey) || isOwn) signs[note.id] = Sign.of(note.alter);
      last[spot] = note.alter;
    }
  }

  void _addRests(Clef clef) {
    var at = 0;
    for (final note in score.notes.where((note) => note.clef == clef)) {
      _fillWithRests(clef, at, note.start);
      at = note.end;
    }
    _fillWithRests(clef, at, score.capacity);
  }

  void _fillWithRests(Clef clef, int from, int to) {
    final perBar = score.meter.ticks;
    var at = from;
    while (at < to) {
      final inBar = at % perBar;
      final room = (to - at).clamp(0, perBar - inBar);
      if (room == perBar) {
        rests.add(Rest(start: at, value: .whole, clef: clef, isWholeBar: true));
        at += perBar;
        continue;
      }
      final value = switch (room) {
        _ when at.isOdd => NoteValue.eighth,
        // Half rests only go on beats 1 and 3 of four, so the middle of the bar is always visible.
        >= 4 when score.meter == .fourFour && inBar % 4 == 0 => NoteValue.half,
        >= 2 => NoteValue.quarter,
        _ => NoteValue.eighth,
      };
      rests.add(Rest(start: at, value: value, clef: clef));
      at += value.ticks;
    }
  }

  void _addBeams(List<Piece> pieces) {
    for (var i = 1; i < pieces.length; i++) {
      final (first, second) = (pieces[i - 1], pieces[i]);
      if (first.value == .eighth &&
          second.value == .eighth &&
          first.start % ticksPerBeat == 0 &&
          second.start == first.start + 1) {
        beams.add((first, second));
      }
    }
  }
}
