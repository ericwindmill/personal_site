import 'dart:io';
import 'dart:isolate';

import 'package:image/image.dart';

/// Makes the small copies of the covers that the wall uses, in `web/covers/small/`.
/// The deploy runs this before each build, so the copies aren't saved in git.
Future<void> main() async {
  final folder = Directory('web/covers/small');
  if (folder.existsSync()) folder.deleteSync(recursive: true);
  folder.createSync();
  final covers = [
    for (final file in Directory('web/covers').listSync().whereType<File>())
      if (RegExp(r'\.(jpg|png|webp)$').hasMatch(file.path)) file.path,
  ];
  final made = await Future.wait([for (final cover in covers) Isolate.run(() => _shrink(cover))]);
  stdout.writeln('Made ${made.where((isMade) => isMade).length} small copies of ${covers.length} covers');
}

/// Twice the width of a cover on the wall, for sharp screens.
const _width = 600;

/// Makes a copy, unless the cover is already that small.
bool _shrink(String path) {
  final cover = decodeImage(File(path).readAsBytesSync());
  if (cover == null) throw FormatException('$path is not a picture this can read');
  if (cover.width <= _width) return false;
  final name = path.split('/').last.split('.').first;
  final small = copyResize(cover, width: _width, interpolation: Interpolation.average);
  File('web/covers/small/$name.jpg').writeAsBytesSync(encodeJpg(small, quality: 80));
  return true;
}
