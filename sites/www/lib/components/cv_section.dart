import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../constants/theme.dart';

/// A titled section of the CV, e.g. "Work" or "Writing".
class CvSection extends StatelessComponent {
  const CvSection({required this.title, required this.children, super.key});

  final String title;
  final List<Component> children;

  @override
  Component build(BuildContext context) {
    return section(classes: 'cv-section', [
      h2([.text(title)]),
      ...children,
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.cv-section', [
      css('&').styles(
        padding: .symmetric(vertical: (unit * 2.4).px),
        border: Border.only(
          top: BorderSide(color: colorRule, width: 1.px),
        ),
      ),
      css('h2').styles(
        margin: .only(bottom: (unit * 1.2).px),
        color: colorMuted,
        fontSize: 0.8.rem,
        fontWeight: .w500,
        letterSpacing: 0.08.em,
        textTransform: .upperCase,
      ),
    ]),
  ];
}
