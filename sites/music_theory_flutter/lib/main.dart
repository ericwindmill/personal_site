import 'package:material_ui/material_ui.dart';

import 'staff/sandbox.dart';

void main() => runApp(const MusicTheoryApp());

class MusicTheoryApp extends StatelessWidget {
  const MusicTheoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Playable staff, in Flutter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(seedColor: ink, primary: ink),
        splashFactory: NoSplash.splashFactory,
      ),
      home: const Scaffold(backgroundColor: Colors.white, body: Sandbox()),
    );
  }
}
