import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

import '../content/links.dart';

const _star =
    '<svg aria-hidden="true" viewBox="0 0 100 100"><polygon fill="#000" stroke="#000" stroke-width="3" '
    'stroke-linejoin="round" points="50,2 67.6,25.7 95.7,35.2 78.5,59.3 78.2,88.8 50,80 21.8,88.8 21.5,59.3 '
    '4.3,35.2 32.4,25.7"/></svg>';

/// The one link here with its own hover effect: a black star grows behind it, then fills the
/// screen on the way to Perfect Albums. That site opens with the star shrinking away.
@client
class PerfectAlbumsLink extends StatefulComponent {
  const PerfectAlbumsLink({super.key});

  @override
  State<PerfectAlbumsLink> createState() => _PerfectAlbumsLinkState();

  @css
  static List<StyleRule> get styles => [
    css('.link-list .perfect-albums', [
      css('&').styles(raw: {'position': 'relative', 'z-index': '3', 'isolation': 'isolate'}),
      css('&:hover, &:focus-visible').styles(raw: {'color': '#fff', 'text-decoration': 'none', 'outline': 'none'}),
      css('&').styles(raw: {'transition': 'color .2s'}),
      css('svg').styles(
        raw: {
          'position': 'absolute',
          'z-index': '-1',
          'left': '50%',
          'top': '50%',
          'width': '190%',
          'aspect-ratio': '1',
          'transform': 'translate(-50%, -50%) scale(0)',
          'transition': 'transform .45s cubic-bezier(.3, 1.4, .5, 1)',
          'pointer-events': 'none',
        },
      ),
      css('&:hover svg, &:focus-visible svg').styles(raw: {'transform': 'translate(-50%, -50%) scale(1)'}),
      css('polygon').styles(raw: {'transform-origin': '50px 50px'}),
      css('&:hover polygon, &:focus-visible polygon').styles(raw: {'animation': 'star-turn 14s linear infinite'}),
    ]),
    css('.star-wipe', [
      css('&').styles(
        raw: {'position': 'fixed', 'inset': '0', 'z-index': '20', 'overflow': 'hidden', 'pointer-events': 'none'},
      ),
      css('svg').styles(
        raw: {
          'position': 'absolute',
          'left': 'var(--x)',
          'top': 'var(--y)',
          'width': '600vmax',
          'height': '600vmax',
          'margin': '-300vmax',
          'animation': 'star-wipe .7s ease-in both',
        },
      ),
    ]),
    css.keyframes('star-turn', {
      'to': const Styles(raw: {'transform': 'rotate(360deg)'}),
    }),
    css.keyframes('star-wipe', {
      'from': const Styles(raw: {'transform': 'scale(0) rotate(-70deg)'}),
    }),
  ];
}

class _PerfectAlbumsLinkState extends State<PerfectAlbumsLink> {
  /// The middle of the link, where the star grows from, or null while there is no wipe.
  ({double x, double y})? _wipe;
  JSFunction? _onPageShow;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) return;
    // Coming back with the back button can show this page just as it was left, covered by the star.
    _onPageShow = ((web.Event _) => setState(() => _wipe = null)).toJS;
    web.window.addEventListener('pageshow', _onPageShow);
  }

  @override
  void dispose() {
    if (_onPageShow case final listener?) web.window.removeEventListener('pageshow', listener);
    super.dispose();
  }

  Future<void> _open(web.Event event) async {
    final click = event as web.MouseEvent;
    // Leave opening in a new tab alone, and skip the show for anyone who asked for less motion.
    if (click.metaKey || click.ctrlKey || click.shiftKey || click.altKey) return;
    if (web.window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    event.preventDefault();
    if (_wipe != null) return;
    final box = (event.currentTarget as web.Element).getBoundingClientRect();
    setState(() => _wipe = (x: box.left + box.width / 2, y: box.top + box.height / 2));
    await Future<void>.delayed(const Duration(milliseconds: 700));
    web.window.location.href = '$perfectAlbumsUrl/#star';
  }

  @override
  Component build(BuildContext context) {
    return .fragment([
      a(
        classes: 'perfect-albums',
        href: perfectAlbumsUrl,
        events: {'click': _open},
        const [RawText(_star), .text('Perfect Albums')],
      ),
      if (_wipe case (:final x, :final y))
        div(classes: 'star-wipe', styles: Styles(raw: {'--x': '${x}px', '--y': '${y}px'}), const [RawText(_star)]),
    ]);
  }
}
