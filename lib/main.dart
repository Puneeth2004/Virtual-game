import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'game/friends_pg_game.dart';
import 'ui/hud.dart';

void main() {
  final container = ProviderContainer();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: FriendsPgApp(container: container),
    ),
  );
}

class FriendsPgApp extends StatefulWidget {
  const FriendsPgApp({super.key, required this.container});
  final ProviderContainer container;

  @override
  State<FriendsPgApp> createState() => _FriendsPgAppState();
}

class _FriendsPgAppState extends State<FriendsPgApp> {
  late final game = FriendsPgGame(widget.container);

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Friends PG',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFFE57373), useMaterial3: true),
    home: Scaffold(
      body: Stack(
        children: [
          GameWidget(game: game),
          Hud(game: game),
        ],
      ),
    ),
  );
}
