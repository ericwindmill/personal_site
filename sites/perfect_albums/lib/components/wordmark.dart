import 'dart:math';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../theme.dart';

/// The big "Perfect Albums". Letters near the pointer stay heavy and flare out, the rest go thin.
@client
class Wordmark extends StatefulComponent {
  const Wordmark({this.hasIntro = true, super.key});

  /// Whether the letters move when the page opens.
  final bool hasIntro;

  @override
  State<Wordmark> createState() => _WordmarkState();

  static const _letterCount = 13;

  /// How long the opening takes, in seconds.
  static const _introTime = 5.2;

  /// The opening: a thin title waits, a swell runs along it and back, then every letter slowly grows.
  static Map<String, Styles> _intro(int letter) {
    const sweep = .8;
    const swell = .3;
    final along = letter / (_letterCount - 1);
    final there = .8 + sweep * along;
    final back = 1.9 + sweep * (1 - along);

    String at(double seconds) => '${(seconds / _introTime * 100).toStringAsFixed(2)}%';
    Styles shape(int weight, int flare) =>
        Styles(raw: {'font-weight': '$weight', 'font-variation-settings': "'FLAR' $flare, 'VOLM' $flare"});
    final thin = shape(100, 0);
    final swollen = shape(750, 100);

    return {
      '0%, ${at(there - swell)}': thin,
      at(there): swollen,
      // Near the end of the line, the swell comes back before the letter has settled.
      if (back - there < 2 * swell)
        at((there + back) / 2): shape(400, 50)
      else
        '${at(there + swell)}, ${at(back - swell)}': thin,
      at(back): swollen,
      '${at(back + swell)}, ${at(3)}': thin,
      '100%': shape(900, 0),
    };
  }

  @css
  static List<StyleRule> get styles => [
    css('.wordmark', [
      // Each word fills a fixed width, so its outer letters stay put while the ones between them change.
      css('&').styles(
        raw: {
          'display': 'flex',
          'justify-content': 'space-between',
          'padding-top': 'clamp(28px, 4vw, 56px)',
          'font-size': '12.7vw',
          'line-height': '1',
          'letter-spacing': '0',
          'cursor': 'default',
          'user-select': 'none',
        },
      ),
      css('.word').styles(raw: {'display': 'flex', 'justify-content': 'space-between', 'width': '47.5%'}),
      css('.word + .word').styles(raw: {'width': '49%'}),
      css('.letter').styles(
        raw: {
          'transition': 'font-weight .3s ease-out, font-variation-settings .3s ease-out',
          'animation': 'letter-0 ${_introTime}s ease-in-out backwards',
        },
      ),
      css.media(narrow, [
        css('&').styles(raw: {'flex-direction': 'column', 'font-size': '25vw', 'line-height': '.9'}),
        css('.word, .word + .word').styles(raw: {'width': '100%'}),
      ]),
    ]),
    for (var letter = 0; letter < _letterCount; letter++) css.keyframes('letter-$letter', _intro(letter)),
  ];
}

class _WordmarkState extends State<Wordmark> {
  static const _words = ['Perfect', 'Albums'];

  /// How close the pointer is to each letter, from 0 to 1, or null when it's elsewhere.
  List<double>? _nearness;

  void _follow(web.Event event) {
    final pointer = event as web.PointerEvent;
    if (pointer.pointerType != 'mouse') return;
    final letters = (event.currentTarget as web.Element).querySelectorAll('.letter');
    final nearness = <double>[];
    for (var i = 0; i < letters.length; i++) {
      final box = (letters.item(i) as web.Element).getBoundingClientRect();
      final dx = (pointer.x - box.left - box.width / 2) / box.height;
      final dy = (pointer.y - box.top - box.height / 2) / box.height;
      nearness.add(exp(-(dx * dx + dy * dy / 4) * 1.6));
    }
    setState(() => _nearness = nearness);
  }

  Styles _shape(int letter) {
    final intro = {'animation-name': component.hasIntro ? 'letter-$letter' : 'none'};
    final near = _nearness?[letter];
    if (near == null) return Styles(raw: intro);
    final flare = (100 * near).round();
    return Styles(
      raw: {
        ...intro,
        'font-weight': '${(200 + 700 * near).round()}',
        'font-variation-settings': "'FLAR' $flare, 'VOLM' $flare",
      },
    );
  }

  @override
  Component build(BuildContext context) {
    var start = 0;
    return h1(
      classes: 'wordmark gutter',
      attributes: {'aria-label': _words.join(' ')},
      events: {'pointermove': _follow, 'pointerleave': (_) => setState(() => _nearness = null)},
      [
        for (final word in _words) _word(word, start: (start += word.length) - word.length),
      ],
    );
  }

  Component _word(String word, {required int start}) {
    return span(
      classes: 'word',
      attributes: {'aria-hidden': 'true'},
      [
        for (final (i, character) in word.split('').indexed)
          span(
            classes: 'letter',
            styles: _shape(start + i),
            [.text(character)],
          ),
      ],
    );
  }
}
