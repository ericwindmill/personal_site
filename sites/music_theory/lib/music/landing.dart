import 'score.dart';

enum LandingKind {
  /// Between two notes, or right on one, which goes before it.
  insert,

  /// Into a rest.
  fill,

  /// In place of the note it was held over.
  replace,

  /// Back where it was picked up. Only its pitch can change.
  home,
}

/// Where a note would go if it were let go now.
class Landing {
  const Landing(this.kind, this.start, {this.over});

  final LandingKind kind;
  final int start;

  /// The note underneath, which holding still would replace.
  final int? over;

  /// Works out the landing for a note held at [at], in ticks.
  ///
  /// [base] is the staff without the held note. It has to stay the same for the whole drag. If this looked at the
  /// preview instead, the notes that moved aside would change the answer, and the staff would flicker.
  factory Landing.find(Score base, {required double at, required NoteValue value, int? home, int? replacing}) {
    if (home != null && (at - home).abs() <= .75) return Landing(.home, home);

    final nearest = base.notes.fold<Note?>(null, (best, note) {
      return best == null || (note.start - at).abs() < (best.start - at).abs() ? note : best;
    });
    if (nearest != null && (nearest.start - at).abs() <= .6) {
      return Landing(nearest.id == replacing ? .replace : .insert, nearest.start, over: nearest.id);
    }

    // The empty stretch around it, or the one that starts where the note it is over ends.
    var from = 0;
    var to = base.capacity;
    for (final note in base.notes) {
      if (note.start <= at) {
        from = note.end;
      } else {
        to = note.start;
        break;
      }
    }
    if (from >= to) return Landing(.insert, from);

    // In a rest, notes line up with the beat, so they are easy to count.
    final spots = [
      from,
      if (home != null && home > from && home < to) home,
      for (var tick = from + 1; tick < to; tick++)
        if (value == .eighth || tick % ticksPerBeat == 0) tick,
    ];
    final spot = spots.reduce((best, spot) => (spot - at).abs() < (best - at).abs() ? spot : best);
    return Landing(spot == home ? .home : .fill, spot);
  }

  /// The staff after [note] lands. [original] is the staff before it was picked up.
  ///
  /// A note that moves in between others trades places with them. One that moves into a rest, or replaces another
  /// note, leaves a rest behind.
  Score apply(Score original, Note note) {
    final isMove = original.note(note.id) != null;
    final base = original.remove(note.id);
    return switch (kind) {
      .replace => base.replace(over!, note),
      .insert when isMove => original.reorder(note, start),
      _ => base.insert(note.at(start)),
    };
  }
}
