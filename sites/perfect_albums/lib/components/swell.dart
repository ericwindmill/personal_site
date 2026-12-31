import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// A text button that gets heavier on hover, and stays heavy while [isOn].
class SwellButton extends StatelessComponent {
  const SwellButton(this.label, {required this.onClick, this.isOn, this.classes = '', super.key});

  final String label;
  final VoidCallback onClick;

  /// Whether it is switched on, or null if it isn't a switch.
  final bool? isOn;
  final String classes;

  @override
  Component build(BuildContext context) {
    return button(
      type: .button,
      classes: 'swell $classes',
      attributes: {'data-text': label, if (isOn != null) 'aria-pressed': '$isOn'},
      onClick: onClick,
      [
        span([.text(label)]),
      ],
    );
  }
}

/// A link that gets heavier on hover.
class SwellLink extends StatelessComponent {
  const SwellLink(this.label, {required this.href, this.isCurrent = false, super.key});

  final String label;
  final String href;

  /// Whether it leads to the page it's on, which keeps it heavy.
  final bool isCurrent;

  @override
  Component build(BuildContext context) {
    return a(
      classes: 'swell',
      href: href,
      attributes: {'data-text': label, if (isCurrent) 'aria-current': 'page'},
      [
        span([.text(label)]),
      ],
    );
  }
}
