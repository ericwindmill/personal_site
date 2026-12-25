import 'package:material_ui/material_ui.dart';

import 'look/art.dart';
import 'look/colors.dart';
import 'sound/sound.dart';
import 'staff/sandbox.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MusicTheoryApp(art: await Art.load(), sound: Sound()));
}

class MusicTheoryApp extends StatelessWidget {
  const MusicTheoryApp({required this.art, required this.sound, super.key});

  final Art art;
  final Sound sound;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Make a tune',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: .dark,
        fontFamily: 'Jersey 15',
        colorScheme: ColorScheme.fromSeed(seedColor: gold, brightness: .dark, surface: sky),
        splashFactory: NoSplash.splashFactory,
      ),
      home: Scaffold(
        backgroundColor: sky,
        body: Sandbox(art: art, sound: sound),
      ),
    );
  }
}
