import 'package:jaspr/dom.dart';

// The Windmill palette.
const paper = '#FFFFFF';
const ink = '#17171A';
const navy = '#1C2A78';
const sky = '#F8CDD4';
const rose = '#F6A9A6';
const apricot = '#FBA765';
const orange = '#FF9A3D';
const codeBackground = '#F4F4F6';
const muted = '#66666E';

const serif = 'Literata, Georgia, serif';
const sans = "'Instrument Sans', Arial, sans-serif";
const mono = 'ui-monospace, Menlo, Consolas, monospace';

/// The page's left and right margin.
const gutter = 'clamp(20px, 5vw, 72px)';

const fontsUrl =
    'https://fonts.googleapis.com/css2'
    '?family=Literata:ital,opsz,wght@0,7..72,300..700;1,7..72,300..700'
    '&family=Instrument+Sans:wght@400..700'
    '&display=swap';

/// Below this width the timeline turns vertical and lists stack.
const narrow = MediaQuery.all(maxWidth: Unit.pixels(760));

/// Site-wide styles. Everything else sits next to the component it styles.
@css
List<StyleRule> get styles => [
  css('*, *::before, *::after').styles(raw: {'box-sizing': 'border-box', 'min-width': '0'}),
  css('html').styles(raw: {'-webkit-text-size-adjust': '100%'}),
  css('body').styles(
    raw: {
      'margin': '0',
      'overflow-x': 'clip',
      'background': paper,
      'color': ink,
      'font': '400 19px/1.6 $serif',
    },
  ),
  css('h1, h2, h3, p, ul').styles(raw: {'margin': '0'}),
  css('h1, h2, h3').styles(raw: {'font-weight': '500'}),
  css('a', [
    css('&').styles(
      raw: {'color': 'inherit', 'text-underline-offset': '.18em', 'text-decoration-thickness': '1px'},
    ),
    css('&:hover').styles(raw: {'text-decoration-thickness': '2px'}),
  ]),
  css('a:focus-visible, button:focus-visible').styles(
    raw: {'outline': '3px solid currentColor', 'outline-offset': '4px'},
  ),
  css('.gutter').styles(raw: {'padding-left': gutter, 'padding-right': gutter}),
  css('.section-title').styles(
    raw: {
      'font-size': 'clamp(38px, 5vw, 62px)',
      'line-height': '1.05',
      'letter-spacing': '-.02em',
      'scroll-margin-top': '24px',
    },
  ),
  css('.arrow-link').styles(
    raw: {
      'display': 'inline-flex',
      'align-items': 'center',
      'gap': '12px',
      'min-height': '48px',
      'font': '600 18px/1.6 $sans',
    },
  ),
  css.media(const MediaQuery.raw('(prefers-reduced-motion: reduce)'), [
    css('*, *::before, *::after').styles(
      raw: {'transition': 'none !important', 'animation': 'none !important'},
    ),
  ]),
];
