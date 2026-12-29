import 'package:web/web.dart' show window;

import 'saved.dart';

Saved createSaved() => _WebSaved();

/// Keeps things in the browser. Some browsers refuse that, such as with cookies turned off. Then they last until the
/// page closes.
class _WebSaved extends Memory {
  static String _key(String thing) => 'staff-board.$thing';

  @override
  Set<String> read(String thing) {
    final ids = super.read(thing);
    try {
      final text = window.localStorage.getItem(_key(thing)) ?? '';
      ids.addAll(text.split(',').where((id) => id.isNotEmpty));
    } catch (_) {}
    return ids;
  }

  @override
  void add(String thing, Iterable<String> ids) {
    super.add(thing, ids);
    try {
      window.localStorage.setItem(_key(thing), read(thing).join(','));
    } catch (_) {}
  }
}
