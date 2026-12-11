import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:standup/providers/participants_provider.dart';

// ── Fake notifier ─────────────────────────────────────────────────────────────

class _FakeParticipantsNotifier extends ParticipantsNotifier {
  @override
  ParticipantsState build() {
    state = const ParticipantsState(
      people: [],
      currentPersonIndex: 0,
      showAddPerson: false,
      hasValidClipboardContent: false,
    );
    return state;
  }
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('ParticipantsNotifier', () {
    late ProviderContainer container;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      container = ProviderContainer(
        overrides: [
          participantsProvider.overrideWith(_FakeParticipantsNotifier.new),
        ],
      );
      addTearDown(container.dispose);
    });

    ParticipantsState readState() => container.read(participantsProvider);
    ParticipantsNotifier notifier() =>
        container.read(participantsProvider.notifier);

    group('initial state', () {
      test('starts with empty people list', () {
        expect(readState().people, isEmpty);
      });

      test('starts with currentPersonIndex 0', () {
        expect(readState().currentPersonIndex, 0);
      });

      test('starts with showAddPerson false', () {
        expect(readState().showAddPerson, isFalse);
      });

      test('starts with hasValidClipboardContent false', () {
        expect(readState().hasValidClipboardContent, isFalse);
      });
    });

    group('addPerson', () {
      test('adds a person to the list', () {
        notifier().addPerson('Alice');
        expect(readState().people, ['Alice']);
      });

      test('trims whitespace from name', () {
        notifier().addPerson('  Bob  ');
        expect(readState().people, ['Bob']);
      });

      test('does not add empty name', () {
        notifier().addPerson('   ');
        expect(readState().people, isEmpty);
      });

      test('does not add duplicate (case-insensitive)', () {
        notifier().addPerson('Alice');
        notifier().addPerson('alice');
        expect(readState().people, ['Alice']);
      });

      test('closes add person dialog after adding', () {
        notifier().setShowAddPerson(true);
        notifier().addPerson('Alice');
        expect(readState().showAddPerson, isFalse);
      });

      test('closes add person dialog on duplicate', () {
        notifier().addPerson('Alice');
        notifier().setShowAddPerson(true);
        notifier().addPerson('alice');
        expect(readState().showAddPerson, isFalse);
      });

      test('adds multiple unique people in order', () {
        notifier().addPerson('Alice');
        notifier().addPerson('Bob');
        notifier().addPerson('Carol');
        expect(readState().people, ['Alice', 'Bob', 'Carol']);
      });
    });

    group('removePerson', () {
      void setupThreePeople() {
        notifier().addPerson('Alice');
        notifier().addPerson('Bob');
        notifier().addPerson('Carol');
      }

      test('removes person at given index', () {
        setupThreePeople();
        notifier().removePerson(1);
        expect(readState().people, ['Alice', 'Carol']);
      });

      test('removes first person', () {
        setupThreePeople();
        notifier().removePerson(0);
        expect(readState().people, ['Bob', 'Carol']);
      });

      test('removes last person', () {
        setupThreePeople();
        notifier().removePerson(2);
        expect(readState().people, ['Alice', 'Bob']);
      });

      test('adjusts current index when it goes out of bounds', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(2);
        notifier().removePerson(2);
        expect(readState().currentPersonIndex, 1);
      });

      test('resets current index to 0 when list becomes empty', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(0);
        notifier().removePerson(0);
        notifier().removePerson(0);
        notifier().removePerson(0);
        expect(readState().people, isEmpty);
        expect(readState().currentPersonIndex, 0);
      });

      test('removes only person in list', () {
        notifier().clearAllParticipants();
        notifier().addPerson('Solo');
        notifier().removePerson(0);
        expect(readState().people, isEmpty);
        expect(readState().currentPersonIndex, 0);
      });
    });

    group('clearAllParticipants', () {
      test('removes all people and resets index', () {
        notifier().addPerson('Alice');
        notifier().addPerson('Bob');
        notifier().setCurrentPersonIndex(1);
        notifier().clearAllParticipants();
        expect(readState().people, isEmpty);
        expect(readState().currentPersonIndex, 0);
      });
    });

    group('shuffleParticipants', () {
      test('does nothing with 0 or 1 participant', () {
        // 0 participants
        notifier().shuffleParticipants();
        expect(readState().people, isEmpty);
        expect(readState().currentPersonIndex, 0);

        // 1 participant
        notifier().addPerson('Alice');
        notifier().shuffleParticipants();
        expect(readState().people, ['Alice']);
        expect(readState().currentPersonIndex, 0);
      });

      test('shuffles and resets current index to 0', () {
        notifier().addPerson('Alice');
        notifier().addPerson('Bob');
        notifier().addPerson('Carol');
        notifier().addPerson('Dave');
        notifier().addPerson('Eve');
        notifier().setCurrentPersonIndex(3);
        notifier().shuffleParticipants();
        // After shuffle, same people exist, order may differ, index reset to 0
        expect(readState().people,
            containsAll(['Alice', 'Bob', 'Carol', 'Dave', 'Eve']));
        expect(readState().people.length, 5);
        expect(readState().currentPersonIndex, 0);
      });
    });

    group('setCurrentPersonIndex', () {
      void setupThreePeople() {
        notifier().addPerson('Alice');
        notifier().addPerson('Bob');
        notifier().addPerson('Carol');
      }

      test('sets index to a valid position', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(2);
        expect(readState().currentPersonIndex, 2);
      });

      test('ignores negative index', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(-1);
        expect(readState().currentPersonIndex, 0);
      });

      test('ignores index beyond list bounds', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(99);
        expect(readState().currentPersonIndex, 0);
      });

      test('ignores index equal to list length', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(3);
        expect(readState().currentPersonIndex, 0);
      });
    });

    group('previousPerson', () {
      void setupThreePeople() {
        notifier().addPerson('Alice');
        notifier().addPerson('Bob');
        notifier().addPerson('Carol');
      }

      test('moves to previous person', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(1);
        notifier().previousPerson();
        expect(readState().currentPersonIndex, 0);
      });

      test('does not go below 0', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(0);
        notifier().previousPerson();
        expect(readState().currentPersonIndex, 0);
      });
    });

    group('nextPerson', () {
      void setupThreePeople() {
        notifier().addPerson('Alice');
        notifier().addPerson('Bob');
        notifier().addPerson('Carol');
      }

      test('moves to next person', () {
        setupThreePeople();
        notifier().nextPerson();
        expect(readState().currentPersonIndex, 1);
      });

      test('does not go past last person', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(2);
        notifier().nextPerson();
        expect(readState().currentPersonIndex, 2);
      });
    });

    group('absent people', () {
      void setupFourPeople() {
        for (final name in ['Alice', 'Bob', 'Carol', 'Dave']) {
          notifier().addPerson(name);
        }
      }

      test('toggleAbsent marks a person absent and present again', () {
        setupFourPeople();
        notifier().toggleAbsent(2);
        expect(readState().absentPeople, {'Carol'});
        expect(readState().activePeople, ['Alice', 'Bob', 'Dave']);

        notifier().toggleAbsent(2);
        expect(readState().absentPeople, isEmpty);
        expect(readState().activePeople, ['Alice', 'Bob', 'Carol', 'Dave']);
      });

      test('nextPerson and previousPerson skip absent people', () {
        setupFourPeople();
        notifier().toggleAbsent(1);
        notifier().toggleAbsent(2);

        notifier().nextPerson();
        expect(readState().currentPersonIndex, 3);
        notifier().previousPerson();
        expect(readState().currentPersonIndex, 0);
      });

      test('has no next person when only absent people follow', () {
        setupFourPeople();
        notifier().toggleAbsent(3);
        notifier().setCurrentPersonIndex(2);
        expect(readState().hasNextPerson, isFalse);
        notifier().nextPerson();
        expect(readState().currentPersonIndex, 2);
      });

      test('active person index ignores absent people', () {
        setupFourPeople();
        notifier().toggleAbsent(0);
        notifier().toggleAbsent(1);
        notifier().setCurrentPersonIndex(3);
        expect(readState().activePersonIndex, 1);
        expect(readState().hasPreviousPerson, isTrue);
      });

      test('setActivePersonIndex maps to the index in the full list', () {
        setupFourPeople();
        notifier().toggleAbsent(1);
        notifier().setActivePersonIndex(1);
        expect(readState().currentPersonIndex, 2);
      });

      test('marking the current person absent moves to the next present one',
          () {
        setupFourPeople();
        notifier().toggleAbsent(1);
        notifier().setCurrentPersonIndex(2);
        notifier().toggleAbsent(2);
        expect(readState().currentPersonIndex, 3);
      });

      test('marking the last current person absent moves back', () {
        setupFourPeople();
        notifier().setCurrentPersonIndex(3);
        notifier().toggleAbsent(3);
        expect(readState().currentPersonIndex, 2);
      });

      test('cannot select an absent person', () {
        setupFourPeople();
        notifier().toggleAbsent(2);
        notifier().setCurrentPersonIndex(2);
        expect(readState().currentPersonIndex, 0);
      });

      test('resetCurrentPerson goes to the first present person', () {
        setupFourPeople();
        notifier().setCurrentPersonIndex(3);
        notifier().toggleAbsent(0);
        notifier().resetCurrentPerson();
        expect(readState().currentPersonIndex, 1);
      });

      test('marking everyone absent leaves no active people', () {
        setupFourPeople();
        for (var i = 0; i < 4; i++) {
          notifier().toggleAbsent(i);
        }
        expect(readState().activePeople, isEmpty);

        notifier().toggleAbsent(2);
        expect(readState().currentPersonIndex, 2);
        expect(readState().activePeople, ['Carol']);
      });

      test('removePerson forgets the absent mark', () {
        setupFourPeople();
        notifier().toggleAbsent(1);
        notifier().removePerson(1);
        expect(readState().absentPeople, isEmpty);

        notifier().addPerson('Bob');
        expect(readState().activePeople, contains('Bob'));
      });

      test('clearAllParticipants clears absent people', () {
        setupFourPeople();
        notifier().toggleAbsent(1);
        notifier().clearAllParticipants();
        expect(readState().absentPeople, isEmpty);
      });

      test('shuffleParticipants starts on a present person', () {
        setupFourPeople();
        notifier().toggleAbsent(0);
        notifier().toggleAbsent(1);
        notifier().shuffleParticipants();
        expect(readState().isAbsent(readState().currentPersonIndex), isFalse);
      });
    });

    group('setShowAddPerson', () {
      test('sets to true', () {
        notifier().setShowAddPerson(true);
        expect(readState().showAddPerson, isTrue);
      });

      test('sets to false', () {
        notifier().setShowAddPerson(true);
        notifier().setShowAddPerson(false);
        expect(readState().showAddPerson, isFalse);
      });
    });

    group('movePersonUp', () {
      void setupThreePeople() {
        notifier().addPerson('Alice');
        notifier().addPerson('Bob');
        notifier().addPerson('Carol');
      }

      test('moves person at index up', () {
        setupThreePeople();
        notifier().movePersonUp(1);
        expect(readState().people, ['Bob', 'Alice', 'Carol']);
      });

      test('moves last person up', () {
        setupThreePeople();
        notifier().movePersonUp(2);
        expect(readState().people, ['Alice', 'Carol', 'Bob']);
      });

      test('does not move person at index 0 up', () {
        setupThreePeople();
        notifier().movePersonUp(0);
        expect(readState().people, ['Alice', 'Bob', 'Carol']);
      });

      test('adjusts currentPersonIndex when moving current person', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(1); // Bob is current
        notifier().movePersonUp(1);
        expect(readState().currentPersonIndex, 0);
      });

      test('adjusts index when swap involves displaced current person', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(1); // Bob
        notifier().movePersonUp(2); // Carol moves up, Bob moves down
        expect(readState().currentPersonIndex, 2);
      });
    });

    group('movePersonDown', () {
      void setupThreePeople() {
        notifier().addPerson('Alice');
        notifier().addPerson('Bob');
        notifier().addPerson('Carol');
      }

      test('moves person at index down', () {
        setupThreePeople();
        notifier().movePersonDown(1);
        expect(readState().people, ['Alice', 'Carol', 'Bob']);
      });

      test('moves first person down', () {
        setupThreePeople();
        notifier().movePersonDown(0);
        expect(readState().people, ['Bob', 'Alice', 'Carol']);
      });

      test('does not move last person down', () {
        setupThreePeople();
        notifier().movePersonDown(2);
        expect(readState().people, ['Alice', 'Bob', 'Carol']);
      });

      test('adjusts currentPersonIndex when moving current person', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(1); // Bob is current
        notifier().movePersonDown(1);
        expect(readState().currentPersonIndex, 2);
      });

      test('adjusts index when swap involves displaced current person', () {
        setupThreePeople();
        notifier().setCurrentPersonIndex(1); // Bob
        notifier().movePersonDown(0); // Alice moves down, Bob moves up
        expect(readState().currentPersonIndex, 0);
      });
    });

    group('ParticipantsState.copyWith', () {
      test('returns new instance with updated people', () {
        const state = ParticipantsState(
          people: ['Alice'],
          currentPersonIndex: 0,
          showAddPerson: false,
          hasValidClipboardContent: false,
        );
        final updated = state.copyWith(people: ['Bob']);
        expect(updated.people, ['Bob']);
        expect(updated.currentPersonIndex, 0);
      });

      test('returns new instance with updated index', () {
        const state = ParticipantsState(
          people: ['Alice', 'Bob'],
          currentPersonIndex: 0,
          showAddPerson: false,
          hasValidClipboardContent: false,
        );
        final updated = state.copyWith(currentPersonIndex: 1);
        expect(updated.currentPersonIndex, 1);
        expect(updated.people, ['Alice', 'Bob']);
      });

      test('does not mutate original', () {
        const state = ParticipantsState(
          people: ['Alice'],
          currentPersonIndex: 0,
          showAddPerson: false,
          hasValidClipboardContent: false,
        );
        state.copyWith(people: ['Bob']);
        expect(state.people, ['Alice']);
      });
    });
  });
}
