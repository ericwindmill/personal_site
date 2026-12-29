import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the text inside be selected and copied.
class Copyable extends StatelessWidget {
  const Copyable({required this.focusNode, required this.child, super.key});

  final FocusNode focusNode;
  final Widget child;

  @override
  Widget build(BuildContext context) => Shortcuts(
    // On the web, Flutter leaves these to the browser, which doesn't know what is selected in here.
    shortcuts: const {
      SingleActivator(LogicalKeyboardKey.keyC, meta: true): CopySelectionTextIntent.copy,
      SingleActivator(LogicalKeyboardKey.keyC, control: true): CopySelectionTextIntent.copy,
      SingleActivator(LogicalKeyboardKey.keyA, meta: true): SelectAllTextIntent(.keyboard),
      SingleActivator(LogicalKeyboardKey.keyA, control: true): SelectAllTextIntent(.keyboard),
    },
    child: SelectionArea(focusNode: focusNode, child: child),
  );
}
