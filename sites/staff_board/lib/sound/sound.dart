import 'no_sound.dart' if (dart.library.js_interop) 'web_sound.dart' as platform;

/// A pitch to play. [at] counts from the start of the music.
typedef Tone = ({int midi, Duration at, Duration length});

/// Plays notes at exact times.
abstract interface class Sound {
  /// The sound of the device this runs on.
  factory Sound() => platform.createSound();

  /// Gets ready to play. Until that is done, everything else stays silent.
  Future<void> start();

  /// How long a note on its own sounds.
  static const noteLength = Duration(milliseconds: 700);

  /// Plays one note right away.
  void playNote(int midi);

  /// Plays a whole line of music. All of it is handed to the audio engine at once, which keeps the time, so a slow
  /// frame can't make a note late.
  void playLine(List<Tone> line);

  /// How much of the line has been heard, going by the audio engine. Negative just before it starts, and null when
  /// there is no sound.
  Duration? get position;

  void stop();
}

/// For where there is no sound yet, which is everywhere but the web.
class Silence implements Sound {
  const Silence();

  @override
  Future<void> start() async {}

  @override
  void playNote(int midi) {}

  @override
  void playLine(List<Tone> line) {}

  @override
  Duration? get position => null;

  @override
  void stop() {}
}
