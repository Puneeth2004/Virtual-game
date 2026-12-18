import 'package:flame_test/flame_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_pg/game/characters.dart';
import 'package:friends_pg/game/friends_pg_game.dart';
import 'package:friends_pg/game/pg_layout.dart';
import 'package:friends_pg/state/providers.dart';

void main() {
  test('a seated player stays put until Stand up, then can walk again', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(meProvider.notifier).choose(displayName: 'Mahi', preset: CharacterPreset.byId('f1'));

    final game = await initializeGame(() => FriendsPgGame(c));
    await game.ready();
    final world = game.world;
    final player = world.player;
    final sofa = c.read(layoutProvider).props.firstWhere((p) => p.type == PropType.sofa);

    // Stand next to the sofa (in front of it) and sit.
    player
      ..gx = sofa.at.x + 1.0
      ..gy = sofa.at.y + 1.0;
    final before = (player.gx, player.gy);
    world.sitNear(sofa);
    game.update(0.016);
    expect(player.sitting, isTrue);
    expect(c.read(playerLocationProvider).action?.kind, ActionKind.stand);

    // The joystick does nothing while seated.
    final seated = (player.gx, player.gy);
    game.joystick = const Offset(1, 0);
    for (var i = 0; i < 30; i++) {
      game.update(0.016);
    }
    expect((player.gx, player.gy), seated);
    expect(player.sitting, isTrue);

    // Stand up: back where we stood, and walking works again.
    game.joystick = Offset.zero;
    world.standUp();
    game.update(0.016);
    expect(player.sitting, isFalse);
    expect((player.gx, player.gy), before);
    expect(c.read(playerLocationProvider).action?.kind, isNot(ActionKind.stand));

    game.joystick = const Offset(0, 1);
    for (var i = 0; i < 30; i++) {
      game.update(0.016);
    }
    expect((player.gx, player.gy), isNot(before));
  });
}
