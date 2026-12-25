import 'dart:math';

import '../music/score.dart';

/// Turns times and pitches into places on the screen, and back.
///
/// Every bar is the same width and every eighth has its own fixed spot in it, so a place depends only on this and
/// never on the other notes.
class StaffLayout {
  StaffLayout._(this.meter, this.bars, this.barsPerRow, this.space, this.slot);

  factory StaffLayout.fit(double width, {required Meter meter, required int bars}) {
    // Five, seven or nine pixels of the art, which has notes in just those sizes.
    final space = width < 580
        ? 10.0
        : width < 960
        ? 14.0
        : 18.0;
    late double slot;
    // As many bars to a row as leave room for a finger or a mouse. Measured with 4/4, so rows don't change with
    // the time signature.
    for (final perRow in [bars, 2, 1]) {
      final room = width - _lead * space - perRow * _barPad * space - 2;
      slot = room / (perRow * Meter.fourFour.ticks);
      if (slot >= 1.9 * space || perRow == 1) return StaffLayout._(meter, bars, perRow, space, min(slot, 4 * space));
    }
    throw StateError('unreachable');
  }

  /// Room for the clef and time signature, in spaces.
  static const _lead = 6.2;

  /// From a bar line to the first note after it, in spaces.
  static const _barPad = 1.7;

  /// Phones get tighter rows, so the staff and the notes to drag fit on the screen together.
  double get _above => space < 14 ? 2.6 : 3;
  double get _below => space < 14 ? 3.6 : 3.8;

  static const lowestStep = -4;
  static const highestStep = 12;

  final Meter meter;
  final int bars;
  final int barsPerRow;

  /// Between two staff lines.
  final double space;

  /// Between two eighths.
  final double slot;

  int get rows => (bars / barsPerRow).ceil();
  double get lead => _lead * space;
  double get barWidth => _barPad * space + meter.ticks * slot;

  /// A whole number of pixels, like [space], so every row is drawn the same.
  double get rowHeight => ((_above + 4 + _below) * space / 2).round() * 2;
  double get width => lead + barsPerRow * barWidth;
  double get height => rows * rowHeight;

  int barsIn(int row) => min(barsPerRow, bars - row * barsPerRow);
  int rowOf(int tick) => tick ~/ meter.ticks ~/ barsPerRow;
  double barLeft(int bar) => lead + bar % barsPerRow * barWidth;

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
  double y(int step, int row) => row * rowHeight + (_above + (8 - step) / 2) * space + 1;

  /// The time and pitch at a point, or null when it is off the staff.
  ({double at, int step})? locate(double x, double y) {
    final margin = 2 * space;
    if (x < -margin || x > width + margin || y < -margin || y > height + margin) return null;
    final row = (y / rowHeight).floor().clamp(0, rows - 1);
    final inRow = ((x - lead) / barWidth).floor().clamp(0, barsIn(row) - 1);
    final inBar = (x - lead - inRow * barWidth - _barPad * space) / slot;
    final step = (8 - 2 * ((y - row * rowHeight) / space - _above)).round();
    return (
      at: (row * barsPerRow + inRow) * meter.ticks + inBar.clamp(0, meter.ticks - .01),
      step: step.clamp(lowestStep, highestStep),
    );
  }
}
