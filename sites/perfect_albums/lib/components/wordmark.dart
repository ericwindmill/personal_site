import 'dart:math';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../theme.dart';

/// The big "Perfect Albums". Letters near the pointer get wide, the rest make room by getting thin.
@client
class Wordmark extends StatefulComponent {
  const Wordmark({super.key});

  @override
  State<Wordmark> createState() => _WordmarkState();

  @css
  static List<StyleRule> get styles => [
    css('.wordmark', [
      // Each word fills a fixed width, so its outer letters stay put while the ones between them move.
      css('&').styles(
        raw: {
          'display': 'flex',
          'justify-content': 'space-between',
          'padding-top': 'clamp(28px, 4vw, 56px)',
          'font-size': '11.6vw',
          'line-height': '1',
          'letter-spacing': '0',
          'cursor': 'default',
          'user-select': 'none',
        },
      ),
      css('.word').styles(raw: {'display': 'flex', 'justify-content': 'space-between', 'width': '47.8%'}),
      css('.word + .word').styles(raw: {'width': '49.2%'}),
      css('.letter').styles(
        raw: {
          'transition': 'font-weight .3s ease-out, font-stretch .3s ease-out',
          'animation': 'letter-in .7s cubic-bezier(.2, .8, .3, 1) backwards',
        },
      ),
      css.media(narrow, [
        css('&').styles(raw: {'flex-direction': 'column', 'font-size': '23vw', 'line-height': '.9'}),
        css('.word, .word + .word').styles(raw: {'width': '100%'}),
      ]),
    ]),
    css.keyframes('letter-in', {
      'from': const Styles(raw: {'font-weight': '1', 'font-stretch': '25%'}),
    }),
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
      final dx = (pointer.clientX - box.left - box.width / 2) / box.height;
      final dy = (pointer.clientY - box.top - box.height / 2) / box.height;
      nearness.add(exp(-(dx * dx + dy * dy / 4) * 1.6));
    }
    setState(() => _nearness = nearness);
  }

  /// The letters of a word share its width: what one gains, the others give up.
  Styles _shape(int letter, {required int wordStart, required int wordEnd}) {
    final delay = {'animation-delay': '${letter * 35}ms'};
    final word = _nearness?.sublist(wordStart, wordEnd);
    if (word == null) return Styles(raw: delay);
    final near = word[letter - wordStart];
    final average = word.reduce((sum, value) => sum + value) / word.length;
    final weight = 1000 - 650 * (1 - near) * word.reduce(max);
    final width = 98 + 53 * (near - average);
    return Styles(raw: {...delay, 'font-weight': '${weight.round()}', 'font-stretch': '${width.round()}%'});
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
            styles: _shape(start + i, wordStart: start, wordEnd: start + word.length),
            [.text(character)],
          ),
      ],
    );
  }
}
