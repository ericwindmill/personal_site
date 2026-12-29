import 'dart:math';

import '../music/score.dart';

/// The lowest and the highest step without ledger lines, and with them.
const staffRange = (-1, 9);
const ledgerRange = (-4, 12);

/// Turns times and pitches into places on the screen, and back.
///
/// Every bar is the same width and every eighth has its own fixed spot in it, so a place depends only on this and
/// never on the other notes.
class StaffLayout {
  StaffLayout._(
    this.meter,
    this.bars,
    this.barsPerRow,
    this.space,
    this.slot,
    double height, {
    this.isLesson = false,
    this.hasLedger = true,
  }) : isPlain = false,
       hasSignature = true,
       hasNames = false {
    // Room that is left over goes between the rows, up to a point.
    final more = isLesson && hasLedger ? _ledgerRoom * space : 0;
    final tight = (_tightAbove + 4 + _tightBelow) * space + 2 * more;
    final spare = (min(height / rows, 10.8 * space + 2 * more) - tight).clamp(0, double.infinity);
    // Whole pixels of the art, like [space], so every row is drawn the same.
    _above = ((_tightAbove * space + more + spare / 2) / 2).floor() * 2;
    rowHeight = ((tight + spare) / 2).floor() * 2;
  }

  /// The largest staff that fits. When none does, the smallest, and the page scrolls.
  factory StaffLayout.fit(double width, {required Meter meter, required int bars, double height = double.infinity}) {
    // Whole pixels of the art, which has notes in just these sizes.
    final sizes = [if (width >= 960) 18.0, if (width >= 580 || height.isFinite) 14.0, 12.0, 10.0];
    StaffLayout? layout;
    // How far apart eighths are, in spaces: enough for a finger, or else just enough to tell them apart. That is only
    // for low and wide places, where more rows would be worse.
    for (final apart in [1.9, if (width > 1.2 * height) 1.5]) {
      for (final space in sizes) {
        // Measured with 4/4, so rows don't change with the time signature.
        for (final perRow in [bars, 2, 1]) {
          final room = width - _lead * space - perRow * _barPad * space - 2;
          final slot = room / (perRow * Meter.fourFour.ticks);
          if (slot < apart * space && perRow > 1) continue;
          layout = StaffLayout._(meter, bars, perRow, space, min(slot, 4 * space), height);
          if (slot >= apart * space && layout.height <= height) return layout;
          break;
        }
      }
    }
    return layout!;
  }

  /// A staff for a lesson: a bar or two in one row, as large as it can be. Without eighths, notes can be closer together
  /// than on the free staff.
  factory StaffLayout.lesson(double width, {required Meter meter, required int bars, bool hasLedger = false}) {
    StaffLayout? layout;
    for (final space in [if (width >= 480) 18.0, 14.0, 12.0, 10.0]) {
      final slot = (width - (_lead + bars * _barPad) * space - 2) / (bars * meter.ticks);
      layout = StaffLayout._(
        meter,
        bars,
        bars,
        space,
        min(slot, 2.6 * space),
        .infinity,
        isLesson: true,
        hasLedger: hasLedger,
      );
      if (slot >= 1.4 * space) break;
    }
    return layout!;
  }

  /// A staff without bars, in one row, as large as it can be.
  factory StaffLayout.plain(
    double width, {
    required Meter meter,
    required int bars,
    bool hasNames = false,
    bool hasSignature = false,
    bool hasLedger = false,
  }) {
    final ticks = bars * meter.ticks;
    StaffLayout? layout;
    for (final space in [if (width >= 480) 18.0, 14.0, 12.0, 10.0]) {
      final slot =
          (width - ((hasSignature ? _lead : _plainLead) + 2 * _barPad + (hasNames ? _namesWidth : 0)) * space) / ticks;
      layout = StaffLayout._plain(
        meter,
        bars,
        space,
        min(slot, 2.6 * space),
        hasNames: hasNames,
        hasSignature: hasSignature,
        hasLedger: hasLedger,
      );
      if (slot >= 1.4 * space) break;
    }
    return layout!;
  }

  StaffLayout._plain(
    this.meter,
    this.bars,
    this.space,
    this.slot, {
    required this.hasNames,
    required this.hasSignature,
    required this.hasLedger,
  }) : isPlain = true,
       isLesson = true,
       barsPerRow = bars {
    // Room for letters below the stems.
    final more = hasLedger ? _ledgerRoom : 0;
    _above = ((2.6 + more) * space / 2).floor() * 2;
    rowHeight = ((10.6 + 2 * more) * space / 2).floor() * 2;
  }

  /// Whether there is a time signature.
  final bool hasSignature;

  /// Whether this has no bars or rests. Time is even all the way across, because there are no bars.
  final bool isPlain;

  /// Whether there is room after the staff for the letters of its lines and spaces.
  final bool hasNames;

  /// Room for the clef and time signature, in spaces.
  static const _lead = 6.2;

  /// Room for just the clef.
  static const _plainLead = 3.9;

  /// Room for the letters of the lines and spaces, which are in two columns.
  static const _namesWidth = 3.6;

  /// From a bar line to the first note after it, in spaces.
  static const _barPad = 1.7;

  /// The least room above and below a staff, in spaces.
  static const _tightAbove = 2.2;
  static const _tightBelow = 3.2;

  /// From the top of a row to its highest line.
  late final double _above;

  late final double rowHeight;

  /// More room above and below the staff of a lesson with ledger lines, in spaces.
  static const _ledgerRoom = .9;

  final bool isLesson;

  /// Whether notes can be on ledger lines.
  final bool hasLedger;

  int get lowestStep => hasLedger ? ledgerRange.$1 : staffRange.$1;
  int get highestStep => hasLedger ? ledgerRange.$2 : staffRange.$2;

  final Meter meter;
  final int bars;
  final int barsPerRow;

  /// Between two staff lines.
  final double space;

  /// Between two eighths.
  final double slot;

  int get rows => (bars / barsPerRow).ceil();
  double get lead => (hasSignature ? _lead : _plainLead) * space;
  double get barWidth => _barPad * space + meter.ticks * slot;

  double get width => isPlain ? plainEnd + (hasNames ? _namesWidth * space : 0) : lead + barsPerRow * barWidth;

  /// Where the lines of a plain staff end.
  double get plainEnd => barLeft(bars) + 2 * _barPad * space;
  double get height => rows * rowHeight;

  int barsIn(int row) => min(barsPerRow, bars - row * barsPerRow);
  int rowOf(int tick) => tick ~/ meter.ticks ~/ barsPerRow;
  double barLeft(int bar) => lead + (isPlain ? bar * meter.ticks * slot : bar % barsPerRow * barWidth);

  /// The middle of a note head.
  double x(int tick) => barLeft(tick ~/ meter.ticks) + _barPad * space + tick % meter.ticks * slot;

  /// Where the music is at a moment between ticks. It moves on to the next note, or to the end of the row.
  double xAt(double time) {
    final tick = time.floor();
    final isRowEnd = (tick + 1) % (meter.ticks * barsPerRow) == 0;
    final next = isRowEnd ? barLeft(tick ~/ meter.ticks) + barWidth : x(tick + 1);
    return x(tick) + (next - x(tick)) * (time - tick);
  }

  /// The middle of a line or a space. Lines are one pixel of the art thick, so that is one to the side of its edge.
  double y(int step, int row) => row * rowHeight + _above + (8 - step) / 2 * space + 1;

  /// The middle of the letters or numbers below a row.
  double belowY(int row) => y(0, row) + (isLesson && hasLedger ? 2.7 + _ledgerRoom : 2.7) * space;

  /// The middle of the letter for a line or a space. Lines come first, and spaces are next to them.
  double nameX(int step) => plainEnd + (step.isEven ? 1.2 : 2.8) * space;

  /// The time and pitch at a point, or null when it is off the staff.
  ({double at, int step})? locate(double x, double y) {
    final margin = 2 * space;
    // The boxes to drop a note on are right below the staff of a lesson.
    final below = isLesson && !isPlain ? 0 : margin;
    if (x < -margin || x > width + margin || y < -margin || y > height + below) return null;
    final row = (y / rowHeight).floor().clamp(0, rows - 1);
    final step = (8 - 2 * (y - row * rowHeight - _above) / space).round().clamp(lowestStep, highestStep);
    if (isPlain) return (at: (x - lead - _barPad * space) / slot, step: step);
    final inRow = ((x - lead) / barWidth).floor().clamp(0, barsIn(row) - 1);
    final inBar = (x - lead - inRow * barWidth - _barPad * space) / slot;
    return (
      at: (row * barsPerRow + inRow) * meter.ticks + inBar.clamp(0, meter.ticks - .01),
      step: step,
    );
  }
}
