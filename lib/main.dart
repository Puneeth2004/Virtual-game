import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'game/friends_pg_game.dart';
import 'state/providers.dart';
import 'ui/character_picker.dart';
import 'ui/hud.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Web builds opened with ?a11y turn the accessibility tree on (used for
  // screen readers and automated play-throughs).
  if (kIsWeb && Uri.base.queryParameters.containsKey('a11y')) {
    SemanticsBinding.instance.ensureSemantics();
  }
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  final container = ProviderContainer();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: FriendsPgApp(container: container),
    ),
  );
}

class FriendsPgApp extends ConsumerWidget {
  const FriendsPgApp({super.key, required this.container});
  final ProviderContainer container;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(meProvider.select((m) => m.preset != null));
    return MaterialApp(
      title: 'Frnds PG',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFFD9733F), useMaterial3: true),
      home: chosen ? _PgScreen(container: container) : const CharacterPicker(),
    );
  }
}

class _PgScreen extends StatefulWidget {
  const _PgScreen({required this.container});
  final ProviderContainer container;

  @override
  State<_PgScreen> createState() => _PgScreenState();
}

class _PgScreenState extends State<_PgScreen> {
  late final game = FriendsPgGame(widget.container);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        GameWidget(game: game),
        Hud(game: game),
      ],
    ),
  );
}
