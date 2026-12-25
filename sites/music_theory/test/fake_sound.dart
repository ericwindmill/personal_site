import 'package:music_theory/sound/sound.dart';

/// Keeps what was played, and a clock the tests can move.
class FakeSound implements Sound {
  final notes = <int>[];
  List<Tone>? line;

  @override
  Duration position = .zero;

  @override
  Future<void> start() async {}

  @override
  void playNote(int midi) => notes.add(midi);

  @override
  void playLine(List<Tone> line) => this.line = line;

  @override
  void stop() => line = null;
}
