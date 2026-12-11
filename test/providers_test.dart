import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_pg/game/characters.dart';
import 'package:friends_pg/game/pg_layout.dart';
import 'package:friends_pg/state/providers.dart';

void main() {
  late ProviderContainer c;
  setUp(() {
    c = ProviderContainer();
    c.read(meProvider.notifier).choose(displayName: 'Mahi', preset: CharacterPreset.byId('f1'));
  });
  tearDown(() => c.dispose());

  test('claiming: vacant only, one room per player, first claim wins', () {
    final residents = c.read(residentsProvider.notifier);
    expect(residents.claim(RoomId.bedroomC, c.read(meProvider)), isFalse); // Aditi's
    expect(residents.claim(RoomId.bedroomA, c.read(meProvider)), isTrue);
    expect(c.read(myRoomProvider), RoomId.bedroomA);
    expect(residents.claim(RoomId.bedroomB, c.read(meProvider)), isFalse); // already has one
  });

  test('Let in names one guest and closes when used', () {
    final doors = c.read(doorsProvider.notifier);
    doors.letIn(RoomId.bedroomC, 'me');
    expect(c.read(doorsProvider)[RoomId.bedroomC]?.guestId, 'me');
    expect(DoorsNotifier.window, const Duration(seconds: 30));
    doors.close(RoomId.bedroomC);
    expect(c.read(doorsProvider), isEmpty);
  });

  test('mic is off while ringing; toggles in a call', () async {
    final voice = c.read(voiceProvider.notifier);
    await voice.joinSittingRoom();
    expect(c.read(voiceProvider).status, VoiceStatus.inSittingRoomCall);
    voice.toggleMic();
    expect(c.read(voiceProvider).micOn, isFalse);
    await voice.leave();
    expect(c.read(voiceProvider).status, VoiceStatus.idle);
  });
}
