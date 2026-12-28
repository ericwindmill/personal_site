import '../music/score.dart';

/// What a staff starts with, and what can be done with it.
///
/// The free staff allows everything. Lessons use a plain staff: one row without a time signature, bars or rests, where
/// notes stay put or only go up and down.
class StaffSetup {
  const StaffSetup.free(this.score)
    : isPlain = false,
      movable = null,
      labeled = const {},
      hidden = const {},
      lit = const {},
      names = const {};

  const StaffSetup.plain(
    this.score, {
    this.movable = const {},
    this.labeled = const {},
    this.hidden = const {},
    this.lit = const {},
    this.names = const {},
  }) : isPlain = true;

  final Score score;
  final bool isPlain;

  /// The notes that go up and down. Null when every note can go anywhere.
  final Set<int>? movable;

  bool get isFree => movable == null;

  /// The notes with their letter written below the staff.
  final Set<int> labeled;

  /// The notes whose letter is a question. Nothing gives it away: not their color, and not what screen readers hear.
  final Set<int> hidden;

  /// The lines and spaces that light up all the way across.
  final Set<int> lit;

  /// The lines and spaces with their letter at the end of the staff.
  final Set<int> names;

  /// The same staff once the question is answered, with the notes where they are in [score].
  StaffSetup revealed(Score score) => .plain(score, labeled: {...labeled, ...hidden}, lit: lit, names: names);
}
