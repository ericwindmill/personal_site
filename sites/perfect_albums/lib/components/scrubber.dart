import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

import '../content/album.dart';
import '../content/wall_filter.dart';
import '../theme.dart';

/// The strip beside the list for getting around it quickly, like the one in a phone's photo app.
///
/// Every album has an equal share of it, so dragging moves through the list at an even pace.
class Scrubber extends StatefulComponent {
  const Scrubber({required this.albums, required this.sections, super.key});

  /// What the list shows, in order. Each one's element has its slug as the id.
  final List<AlbumEntry> albums;

  /// The years, letters or tiers to mark along the strip.
  final List<WallSection> sections;

  @override
  State<Scrubber> createState() => _ScrubberState();

  @css
  static List<StyleRule> get styles => [
    css('.scrubber', [
      css('&').styles(
        raw: {
          'position': 'sticky',
          'top': '20px',
          'height': 'calc(100dvh - 40px)',
          'cursor': 'grab',
          'touch-action': 'none',
          'user-select': 'none',
          '-webkit-user-select': 'none',
          '-webkit-touch-callout': 'none',
        },
      ),
      css('&:active').styles(raw: {'cursor': 'grabbing'}),
      css('&:focus-visible').styles(raw: {'outline': '3px solid $white', 'outline-offset': '-3px'}),
      css('.mark', [
        css('&').styles(
          raw: {
            'position': 'absolute',
            'right': '14px',
            'transform': 'translateY(-50%)',
            'color': dim,
            'font-size': '14px',
            'line-height': '1',
            'font-weight': '500',
            'font-variant-numeric': 'tabular-nums',
            'transition': 'color .2s, font-weight .2s',
          },
        ),
        css('&.on').styles(raw: {'color': white, 'font-weight': '900'}),
        // Too close to the one before it to spell out.
        css('&.tick').styles(raw: {'width': '6px', 'height': '2px', 'background': dim}),
      ]),
      css('.thumb', [
        css('&').styles(
          raw: {
            'position': 'absolute',
            'right': '0',
            'width': '5px',
            'height': '32px',
            'background': white,
            'transform': 'translateY(-50%)',
            'transition': 'top .12s ease-out',
          },
        ),
      ]),
      css('.bubble', [
        css('&').styles(
          raw: {
            'position': 'absolute',
            'right': 'calc(100% + 8px)',
            'display': 'grid',
            'gap': '4px',
            'width': 'max-content',
            'max-width': 'min(300px, 65vw)',
            'padding': '14px 18px 16px',
            'background': white,
            'color': black,
            'font-size': '17px',
            'font-weight': '500',
            'line-height': '1.2',
            'pointer-events': 'none',
            'opacity': '0',
            'transform': 'translate(12px, -50%)',
            'transition': 'opacity .15s, transform .15s',
          },
        ),
        css('.medium').styles(raw: {'font-size': 'min(44px, 9vw)', 'line-height': '.9'}),
      ]),
      css('&.held .bubble').styles(raw: {'opacity': '1', 'transform': 'translate(0, -50%)'}),
      css.media(touch, [
        css('.mark').styles(raw: {'font-size': '12px'}),
      ]),
    ]),
  ];
}

class _ScrubberState extends State<Scrubber> {
  /// The album at the top of the screen, or under the finger.
  int _current = 0;
  bool _isHeld = false;
  JSFunction? _onScroll;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) return;
    _onScroll = ((web.Event _) => _followPage()).toJS;
    web.window.addEventListener('scroll', _onScroll);
    context.binding.addPostFrameCallback(_followPage);
  }

  @override
  void didUpdateComponent(Scrubber oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (kIsWeb) context.binding.addPostFrameCallback(_followPage);
  }

  @override
  void dispose() {
    if (_onScroll case final listener?) web.window.removeEventListener('scroll', listener);
    super.dispose();
  }

  /// Finds the last album whose top has passed the upper part of the screen.
  void _followPage() {
    if (!mounted || _isHeld) return;
    final line = web.window.innerHeight / 3;
    var low = 0;
    var high = component.albums.length - 1;
    while (low < high) {
      final middle = (low + high + 1) ~/ 2;
      final top = web.document.getElementById(component.albums[middle].slug)?.getBoundingClientRect().top;
      if (top != null && top <= line) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    if (low != _current) setState(() => _current = low);
  }

  void _jumpTo(int index) {
    final target = index.clamp(0, component.albums.length - 1);
    if (target != _current) setState(() => _current = target);
    web.document.getElementById(component.albums[target].slug)?.scrollIntoView();
  }

  void _drag(web.Event event) {
    final strip = (event.currentTarget as web.Element).getBoundingClientRect();
    // Not clientY, which is typed as a whole number, and touches land between pixels.
    final at = ((event as web.PointerEvent).y - strip.top) / strip.height;
    _jumpTo((at * component.albums.length).floor());
  }

  void _grab(web.Event event) {
    final pointer = event as web.PointerEvent;
    if (pointer.button != 0) return;
    // Keeps the drag going when the finger slides off the strip.
    (event.currentTarget as web.Element).setPointerCapture(pointer.pointerId);
    setState(() => _isHeld = true);
    _drag(event);
  }

  void _letGo(web.Event _) => setState(() => _isHeld = false);

  /// Arrows go album by album, and Page Up and Page Down go section by section.
  void _press(web.Event event) {
    final section = _section(_current);
    final target = switch ((event as web.KeyboardEvent).key) {
      'ArrowDown' || 'ArrowRight' => _current + 1,
      'ArrowUp' || 'ArrowLeft' => _current - 1,
      'PageDown' => section.start + section.count,
      'PageUp' => section.start == _current ? _section(_current - 1).start : section.start,
      'Home' => 0,
      'End' => component.albums.length - 1,
      _ => null,
    };
    if (target == null) return;
    event.preventDefault();
    _jumpTo(target);
  }

  WallSection _section(int index) => component.sections.lastWhere(
    (candidate) => candidate.start <= index,
    orElse: () => component.sections.first,
  );

  /// The middle of an album's share of the strip.
  String _top(int index) => '${((index + .5) / component.albums.length * 100).toStringAsFixed(2)}%';

  @override
  Component build(BuildContext context) {
    // Filtering can shorten the list before the page has scrolled to match.
    final current = _current.clamp(0, component.albums.length - 1);
    final album = component.albums[current];
    final section = _section(current);
    // About as many marks as fit on a short phone.
    final spacing = component.albums.length / 26;
    var lastSpelledOut = double.negativeInfinity;

    return div(
      classes: 'scrubber${_isHeld ? ' held' : ''}',
      attributes: {
        'role': 'slider',
        'tabindex': '0',
        'aria-label': 'Jump to an album',
        'aria-orientation': 'vertical',
        'aria-valuemin': '1',
        'aria-valuemax': '${component.albums.length}',
        'aria-valuenow': '${current + 1}',
        'aria-valuetext': '${section.label}, ${album.title}',
      },
      events: {
        'pointerdown': _grab,
        'pointermove': (event) {
          if (_isHeld) _drag(event);
        },
        'pointerup': _letGo,
        'pointercancel': _letGo,
        'keydown': _press,
      },
      [
        for (final mark in component.sections)
          if (mark.start - lastSpelledOut >= spacing)
            span(
              key: ValueKey(mark.start),
              classes: 'mark${mark == section ? ' on' : ''}',
              styles: Styles(raw: {'top': _top((lastSpelledOut = mark.start.toDouble()).toInt())}),
              [.text(mark.mark)],
            )
          else
            span(
              key: ValueKey(mark.start),
              classes: 'mark tick',
              styles: Styles(raw: {'top': _top(mark.start)}),
              [],
            ),
        span(
          classes: 'thumb',
          styles: Styles(raw: {'top': _top(current)}),
          [],
        ),
        div(
          classes: 'bubble',
          attributes: {'aria-hidden': 'true'},
          // Kept away from the ends so it never leaves the screen.
          styles: Styles(raw: {'top': 'clamp(56px, ${_top(current)}, calc(100% - 56px))'}),
          [
            span(classes: 'medium', [.text(section.label)]),
            span([.text(album.title)]),
          ],
        ),
      ],
    );
  }
}
