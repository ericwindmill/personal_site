/// The short texts of a page, by the names they have in its file in `content/`.
class Words {
  const Words(this._texts);

  final Map<String, String> _texts;

  Iterable<String> get names => _texts.keys;

  /// The text with this name. Each of [values] takes the place of its name in braces.
  String call(String name, [Map<String, Object> values = const {}]) {
    final text = _texts[name] ?? (throw ArgumentError.value(name, 'name', 'There are no words with this name'));
    return text.replaceAllMapped(RegExp(r'\{(\w+)\}'), (match) => '${values[match[1]] ?? match[0]}');
  }
}
