import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math';
import 'dart:typed_data';

import 'package:web/web.dart' hide Float32List;

import 'sound.dart';

Sound createSound() => WebSound();

/// Sound through the browser's own audio system, which keeps the time away from the page. SoLoud also runs in browsers,
/// but it prepares its sound on the page's thread there, which left small clicks in the music.
class WebSound implements Sound {
  /// One for the treble staff and one for the bass staff, so no note is stretched far from its original.
  static const _highMidi = 72;
  static const _lowMidi = 48;
  static const _volume = .4;
  static const _release = .06;

  AudioContext? _context;
  late final AudioBuffer _high;
  late final AudioBuffer _low;
  _Line? _line;

  @override
  Future<void> start() async {
    if (_context != null) return;
    final context = _context = AudioContext();
    AudioBuffer record(Float32List samples) =>
        context.createBuffer(1, samples.length, context.sampleRate)..copyToChannel(samples.toJS, 0);
    _high = record(_drawPluck(context.sampleRate, midi: _highMidi, overtones: 6, falloff: 1.4, fade: 1));
    // Small speakers leave out the lowest part of a low note, so it needs more of the higher parts to be heard.
    _low = record(_drawPluck(context.sampleRate, midi: _lowMidi, overtones: 14, falloff: 1.1, fade: .5));

    final keepAudible = _ignoreSilentMode();

    // Browsers keep a page silent until it is touched, and phones silence it again after a call or a locked screen.
    final wake = ((Event _) {
      if (context.state != 'running') context.resume();
      keepAudible?.call();
    }).toJS;
    for (final event in ['pointerup', 'touchend', 'click', 'keydown']) {
      window.addEventListener(event, wake, true.toJS);
    }
  }

  /// iPhones mute a page's sound in silent mode, even with the volume up, unless it says it is there to be listened to.
  ///
  /// Saying so may not work in a page inside another one, and older iPhones don't know how. There, a silent recording
  /// that plays along does the same, because recordings are never muted. Returns what starts it, if it is needed. That
  /// has to be called from a touch.
  static void Function()? _ignoreSilentMode() {
    final session = (window.navigator as JSObject).getProperty<JSObject?>('audioSession'.toJS);
    session?.setProperty('type'.toJS, 'playback'.toJS);
    final isApplePhone = window.navigator.vendor.startsWith('Apple') && window.navigator.maxTouchPoints > 0;
    if (!isApplePhone || session != null && window.parent == window) return null;

    final silence = HTMLAudioElement()
      ..src = URL.createObjectURL(Blob([_silentWav().toJS].toJS, BlobPropertyBag(type: 'audio/wav')))
      ..loop = true
      ..setAttribute('x-webkit-airplay', 'deny');
    // Otherwise it stays on the lock screen as something that is playing.
    document.addEventListener(
      'visibilitychange',
      ((Event _) {
        if (document.hidden) silence.pause();
      }).toJS,
    );
    return () {
      // Refused for some kinds of touch. The next event of the same touch tries again.
      if (silence.paused) silence.play().toDart.ignore();
    };
  }

  /// A second of nothing, as a WAV file.
  static Uint8List _silentWav() {
    const rate = 44100;
    const size = rate * 2;
    final file = ByteData(44 + size);
    void text(int at, String text) {
      for (final (i, unit) in text.codeUnits.indexed) {
        file.setUint8(at + i, unit);
      }
    }

    text(0, 'RIFF');
    file.setUint32(4, 36 + size, .little);
    text(8, 'WAVEfmt ');
    file
      ..setUint32(16, 16, .little)
      ..setUint16(20, 1, .little)
      ..setUint16(22, 1, .little)
      ..setUint32(24, rate, .little)
      ..setUint32(28, rate * 2, .little)
      ..setUint16(32, 2, .little)
      ..setUint16(34, 16, .little);
    text(36, 'data');
    file.setUint32(40, size, .little);
    return file.buffer.asUint8List();
  }

  @override
  void playNote(int midi) => _play([(midi: midi, at: .zero, length: Sound.noteLength)], delay: 0);

  @override
  // A moment to get everything queued before the first note is due.
  void playLine(List<Tone> line) => _play(line, delay: .1);

  void _play(List<Tone> tones, {required double delay}) {
    stop();
    final context = _context;
    if (context == null) return;
    final start = context.currentTime + delay;
    final output = context.createGain()..connect(context.destination);
    final sources = <AudioBufferSourceNode>[];
    for (final tone in tones) {
      // Middle C and up are for the treble staff.
      final (recording, recordedMidi) = tone.midi >= 60 ? (_high, _highMidi) : (_low, _lowMidi);
      final from = start + _seconds(tone.at);
      final to = from + _seconds(tone.length);
      // Fades out at the end, because a sudden stop clicks.
      final fade = context.createGain()..connect(output);
      fade.gain
        ..setValueAtTime(_volume, from)
        ..setValueAtTime(_volume, max(from, to - _release))
        ..linearRampToValueAtTime(0, to);
      sources.add(
        context.createBufferSource()
          ..buffer = recording
          ..playbackRate.value = pow(2, (tone.midi - recordedMidi) / 12).toDouble()
          ..connect(fade)
          ..start(from)
          ..stop(to),
      );
    }
    _line = (start: start, output: output, sources: sources);
  }

  @override
  Duration? get position {
    final (context, line) = (_context, _line);
    if (context == null || line == null) return null;
    // How long sound takes to get from the browser to the speaker. Older versions of Safari don't say.
    final delay = (context as JSObject).getProperty<JSNumber?>('outputLatency'.toJS)?.toDartDouble ?? 0;
    return Duration(microseconds: ((context.currentTime - delay - line.start) * 1e6).round());
  }

  @override
  void stop() {
    final (context, line) = (_context, _line);
    if (context == null || line == null) return;
    _line = null;
    final now = context.currentTime;
    line.output.gain.setTargetAtTime(0, now, .008);
    for (final source in line.sources) {
      source.stop(now + .06);
    }
  }

  static double _seconds(Duration duration) => duration.inMicroseconds / Duration.microsecondsPerSecond;

  /// A plucked string of sorts: a stack of overtones, where the higher ones fade sooner.
  static Float32List _drawPluck(
    double sampleRate, {
    required int midi,
    required int overtones,
    required double falloff,
    required double fade,
  }) {
    final samples = Float32List((sampleRate * 3.2).round());
    final pitch = 440 * pow(2, (midi - 69) / 12);
    for (var overtone = 1; overtone <= overtones; overtone++) {
      final turn = 2 * pi * pitch * overtone / sampleRate;
      final level = .55 / pow(overtone, falloff);
      for (var i = 0; i < samples.length; i++) {
        final seconds = i / sampleRate;
        samples[i] += level * sin(turn * i) * exp(-seconds * fade * (1.1 + overtone * .9));
      }
    }
    // Eases in over a few milliseconds, because starting at full strength clicks.
    final attack = (sampleRate * .004).round();
    for (var i = 0; i < attack; i++) {
      samples[i] *= i / attack;
    }
    return samples;
  }
}

typedef _Line = ({double start, GainNode output, List<AudioBufferSourceNode> sources});
