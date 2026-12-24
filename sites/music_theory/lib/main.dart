import 'package:material_ui/material_ui.dart';

import 'sound/sound.dart';
import 'staff/sandbox.dart';

void main() => runApp(MusicTheoryApp(sound: Sound()));

class MusicTheoryApp extends StatelessWidget {
  const MusicTheoryApp({required this.sound, super.key});

  final Sound sound;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Playable staff',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(seedColor: ink, primary: ink),
        splashFactory: NoSplash.splashFactory,
      ),
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Sandbox(sound: sound),
      ),
    );
  }
}
