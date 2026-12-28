import 'memory.dart' if (dart.library.js_interop) 'web_saved.dart' as platform;

/// What the app remembers on this device, as a set of ids for each thing.
abstract interface class Saved {
  factory Saved() => platform.createSaved();

  Set<String> read(String thing);

  void add(String thing, Iterable<String> ids);
}

/// Forgets everything when the app closes. For the tests, and for where nothing can be kept yet, which is everywhere
/// but the web.
class Memory implements Saved {
  final _things = <String, Set<String>>{};

  @override
  Set<String> read(String thing) => {...?_things[thing]};

  @override
  void add(String thing, Iterable<String> ids) => (_things[thing] ??= {}).addAll(ids);
}
