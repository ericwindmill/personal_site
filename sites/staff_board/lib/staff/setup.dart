import '../music/score.dart';

/// Whether the beats are counted below the staff.
enum Count {
  off,

  /// Not yet, because they would give away the answer.
  secret,
  shown,
}

/// What a staff starts with, and what can be done with it.
///
/// The free staff allows everything. Lessons have a staff in one row, where notes stay put or only go up and down, or
/// where they can take the place of rests. It is plain, without bars or rests, until a lesson is about those.
class StaffSetup {
  const StaffSetup.free(this.score)
    : isPlain = false,
      hasSignature = true,
      movable = null,
      canAdd = true,
      labeled = const {},
      hidden = const {},
      hidesAdded = false,
      lit = const {},
      litClefs = const {},
      litSigns = const {},
      litKey = false,
      showsSteps = false,
      names = const {},
      count = .off,
      countsHalves = false,
      hasStaff = true,
      hasLedger = true,
      hidesMeter = false;

  const StaffSetup.lesson(
    this.score, {
    bool hasBars = false,
    bool hasSignature = false,
    this.movable = const {},
    this.canAdd = false,
    this.labeled = const {},
    this.hidden = const {},
    this.hidesAdded = false,
    this.lit = const {},
    this.litClefs = const {},
    this.litSigns = const {},
    this.litKey = false,
    this.showsSteps = false,
    this.names = const {},
    this.count = .off,
    this.countsHalves = false,
    this.hasStaff = true,
    this.hasLedger = false,
    this.hidesMeter = false,
  }) : isPlain = !hasBars,
       hasSignature = hasBars || hasSignature;

  final Score score;
  final bool isPlain;

  /// Whether there is a time signature. A plain staff can have one too.
  final bool hasSignature;

  /// The notes that can be changed. Null when all of them can.
  final Set<int>? movable;

  bool get isFree => movable == null;

  /// Whether notes can be added. The ones that were can go anywhere, and be removed. Without this, notes only go up and
  /// down.
  final bool canAdd;

  /// The notes with their letter written below the staff.
  final Set<int> labeled;

  /// The notes whose letter is a question. Nothing gives it away: not their color, and not what screen readers hear.
  final Set<int> hidden;

  /// Whether that goes for the notes that are added, too.
  final bool hidesAdded;

  /// The lines and spaces that light up all the way across.
  final Set<int> lit;

  /// The clefs that light up.
  final Set<Clef> litClefs;

  /// The kinds of signs in front of notes that light up.
  final Set<Sign> litSigns;

  /// Whether the key signature lights up.
  final bool litKey;

  /// Whether a letter between each two notes says if they are a whole or a half step apart.
  final bool showsSteps;

  /// Whether any note has a sharp or a flat, which takes more room.
  bool get hasSigns => score.notes.any((note) => note.alter != 0);

  /// The lines and spaces with their letter at the end of the staff.
  final Set<int> names;

  final Count count;

  /// Whether the "and" between two beats is counted too.
  final bool countsHalves;

  /// Whether the notes are on a staff. In lessons, they can also be on a piano alone.
  final bool hasStaff;

  /// Whether notes can go further above and below the staff than right next to it.
  final bool hasLedger;

  /// Whether the time signature is a question.
  final bool hidesMeter;

  /// The same staff once the question is answered, with the notes where they are in [score].
  StaffSetup revealed(Score score) => .lesson(
    score,
    hasBars: !isPlain,
    hasSignature: hasSignature,
    labeled: {...labeled, ...hidden, if (hidesAdded) ...score.notes.map((note) => note.id)},
    lit: lit,
    litClefs: litClefs,
    litSigns: litSigns,
    litKey: litKey,
    showsSteps: showsSteps,
    names: names,
    count: count == .off ? .off : .shown,
    countsHalves: countsHalves,
    hasStaff: hasStaff,
    hasLedger: hasLedger,
  );

  /// The same staff once the letter of one note is no question anymore. For notes that only stay put.
  StaffSetup naming(int id) => .lesson(
    score,
    hasBars: !isPlain,
    hasSignature: hasSignature,
    labeled: {...labeled, id},
    hidden: hidden.difference({id}),
    lit: lit,
    litClefs: litClefs,
    litSigns: litSigns,
    litKey: litKey,
    showsSteps: showsSteps,
    names: names,
    count: count,
    countsHalves: countsHalves,
    hasStaff: hasStaff,
    hasLedger: hasLedger,
  );
}
