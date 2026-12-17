import 'package:jaspr/dom.dart';

// Carried over from the 11ty site's SCSS.
const unit = 10;
const colorMain = Color('#118dde');
const colorLight = Color('rgba(17, 141, 222, 0.11)');
const colorText = Color('#1f1f1f');
const colorMuted = Color('#5f6368');
const colorRule = Color('#e3e3e3');

const fontStack = FontFamily.list([
  FontFamily('Google Sans'),
  FontFamily('Google Sans Text'),
  FontFamilies.sansSerif,
]);

/// Global styles for the site.
///
/// The @css annotation makes Jaspr render these into the page automatically.
@css
List<StyleRule> get styles => [
  css('*, *::before, *::after').styles(boxSizing: .borderBox),
  css('html, body').styles(
    padding: .zero,
    margin: .zero,
    color: colorText,
    backgroundColor: Colors.white,
    fontFamily: fontStack,
    lineHeight: 1.5.em,
  ),
  css('h1, h2, h3, p, ul').styles(margin: .zero),
  css('a').styles(
    color: colorMain,
    backgroundColor: colorLight,
    textDecoration: TextDecoration.none,
  ),
  css('a:visited').styles(color: colorMain),
  css('a:hover, a:focus-visible').styles(
    textDecoration: TextDecoration(line: .underline),
  ),
];
