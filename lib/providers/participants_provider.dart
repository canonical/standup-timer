import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:math';
import '../services/participant_service.dart';

class ParticipantsState {
  final List<String> people;
  final int currentPersonIndex;
  final bool showAddPerson;
  final bool hasValidClipboardContent;

  /// Names of the people who are not in the meeting. They are skipped by the
  /// timer rotation. This is session-only and is not persisted.
  final Set<String> absentPeople;

  const ParticipantsState({
    required this.people,
    required this.currentPersonIndex,
    required this.showAddPerson,
    required this.hasValidClipboardContent,
    this.absentPeople = const {},
  });

  bool isAbsent(int index) => absentPeople.contains(people[index]);

  /// People that take part in the rotation, in list order.
  List<String> get activePeople =>
      people.where((name) => !absentPeople.contains(name)).toList();

  /// Position of the current person within [activePeople].
  int get activePersonIndex => people
      .take(currentPersonIndex)
      .where((name) => !absentPeople.contains(name))
      .length;

  bool get hasPreviousPerson => activePersonIndex > 0;

  bool get hasNextPerson => activePersonIndex < activePeople.length - 1;

  ParticipantsState copyWith({
    List<String>? people,
    int? currentPersonIndex,
    bool? showAddPerson,
    bool? hasValidClipboardContent,
    Set<String>? absentPeople,
  }) {
    return ParticipantsState(
      people: people ?? this.people,
      currentPersonIndex: currentPersonIndex ?? this.currentPersonIndex,
      showAddPerson: showAddPerson ?? this.showAddPerson,
      hasValidClipboardContent:
          hasValidClipboardContent ?? this.hasValidClipboardContent,
      absentPeople: absentPeople ?? this.absentPeople,
    );
  }
}

class ParticipantsNotifier extends Notifier<ParticipantsState> {
  @override
  ParticipantsState build() {
    state = const ParticipantsState(
      people: [],
      currentPersonIndex: 0,
      showAddPerson: false,
      hasValidClipboardContent: false,
    );
    _loadSavedParticipants();
    _checkClipboardContent();
    return state;
  }

  Future<void> _loadSavedParticipants() async {
    final savedParticipants = await ParticipantService.loadParticipantList();
    state = state.copyWith(people: savedParticipants);
  }

  Future<void> _saveParticipantList() async {
    await ParticipantService.saveParticipantList(state.people);
  }

  Future<void> _checkClipboardContent() async {
    final hasValid = await ParticipantService.hasValidClipboardContent();
    state = state.copyWith(hasValidClipboardContent: hasValid);
  }

  Future<void> checkClipboardContent() async {
    await _checkClipboardContent();
  }

  void addPerson(String name) {
    final trimmedName = name.trim();
    if (trimmedName.isNotEmpty) {
      // Check if participant already exists (case-insensitive)
      final existsAlready = state.people.any(
          (existing) => existing.toLowerCase() == trimmedName.toLowerCase());

      if (!existsAlready) {
        final newPeople = [...state.people, trimmedName];
        state = state.copyWith(
          people: newPeople,
          showAddPerson: false,
        );
        _saveParticipantList();
      } else {
        // Still close the add person dialog even if duplicate
        state = state.copyWith(showAddPerson: false);
      }
    }
  }

  /// Returns the first active person at or after [from], falling back to the
  /// closest active person before it. Returns [from] if everyone is absent.
  static int _nearestActiveIndex(
      List<String> people, Set<String> absentPeople, int from) {
    for (var i = from; i < people.length; i++) {
      if (!absentPeople.contains(people[i])) return i;
    }
    for (var i = min(from, people.length) - 1; i >= 0; i--) {
      if (!absentPeople.contains(people[i])) return i;
    }
    return from;
  }

  void removePerson(int index) {
    final newPeople = [...state.people];
    final removed = newPeople.removeAt(index);
    final newAbsent = {...state.absentPeople}..remove(removed);

    int newCurrentIndex = state.currentPersonIndex;
    if (newCurrentIndex >= newPeople.length && newPeople.isNotEmpty) {
      newCurrentIndex = newPeople.length - 1;
    } else if (newPeople.isEmpty) {
      newCurrentIndex = 0;
    }

    state = state.copyWith(
      people: newPeople,
      currentPersonIndex:
          _nearestActiveIndex(newPeople, newAbsent, newCurrentIndex),
      absentPeople: newAbsent,
    );
    _saveParticipantList();
  }

  void clearAllParticipants() {
    state = state.copyWith(
      people: [],
      currentPersonIndex: 0,
      absentPeople: {},
    );
    _saveParticipantList();
  }

  void shuffleParticipants() {
    if (state.people.length > 1) {
      final shuffledPeople = [...state.people];
      final random = Random.secure();
      shuffledPeople.shuffle(random);
      state = state.copyWith(
        people: shuffledPeople,
        currentPersonIndex:
            _nearestActiveIndex(shuffledPeople, state.absentPeople, 0),
      );
      _saveParticipantList();
    }
  }

  void setCurrentPersonIndex(int index) {
    if (index >= 0 && index < state.people.length && !state.isAbsent(index)) {
      state = state.copyWith(currentPersonIndex: index);
    }
  }

  /// Selects the person at [activeIndex] within [ParticipantsState.activePeople].
  void setActivePersonIndex(int activeIndex) {
    var position = 0;
    for (var i = 0; i < state.people.length; i++) {
      if (state.isAbsent(i)) continue;
      if (position == activeIndex) {
        state = state.copyWith(currentPersonIndex: i);
        return;
      }
      position++;
    }
  }

  /// Moves the current person back to the first active person.
  void resetCurrentPerson() {
    state = state.copyWith(
      currentPersonIndex:
          _nearestActiveIndex(state.people, state.absentPeople, 0),
    );
  }

  /// Toggles whether the person at [index] is in the meeting. If that was the
  /// current person, the turn moves to the nearest person who is present.
  void toggleAbsent(int index) {
    if (index < 0 || index >= state.people.length) return;

    final name = state.people[index];
    final newAbsent = {...state.absentPeople};
    if (!newAbsent.remove(name)) newAbsent.add(name);

    state = state.copyWith(
      absentPeople: newAbsent,
      currentPersonIndex: _nearestActiveIndex(
          state.people, newAbsent, state.currentPersonIndex),
    );
  }

  void previousPerson() {
    for (var i = state.currentPersonIndex - 1; i >= 0; i--) {
      if (!state.isAbsent(i)) {
        state = state.copyWith(currentPersonIndex: i);
        return;
      }
    }
  }

  void nextPerson() {
    for (var i = state.currentPersonIndex + 1; i < state.people.length; i++) {
      if (!state.isAbsent(i)) {
        state = state.copyWith(currentPersonIndex: i);
        return;
      }
    }
  }

  void setShowAddPerson(bool show) {
    state = state.copyWith(showAddPerson: show);
  }

  void movePersonUp(int index) {
    if (index > 0 && index < state.people.length) {
      final newPeople = [...state.people];
      final person = newPeople.removeAt(index);
      newPeople.insert(index - 1, person);

      // Adjust current person index if needed
      int newCurrentIndex = state.currentPersonIndex;
      if (state.currentPersonIndex == index) {
        newCurrentIndex = index - 1;
      } else if (state.currentPersonIndex == index - 1) {
        newCurrentIndex = index;
      }

      state = state.copyWith(
        people: newPeople,
        currentPersonIndex: newCurrentIndex,
      );
      _saveParticipantList();
    }
  }

  void movePersonDown(int index) {
    if (index >= 0 && index < state.people.length - 1) {
      final newPeople = [...state.people];
      final person = newPeople.removeAt(index);
      newPeople.insert(index + 1, person);

      // Adjust current person index if needed
      int newCurrentIndex = state.currentPersonIndex;
      if (state.currentPersonIndex == index) {
        newCurrentIndex = index + 1;
      } else if (state.currentPersonIndex == index + 1) {
        newCurrentIndex = index;
      }

      state = state.copyWith(
        people: newPeople,
        currentPersonIndex: newCurrentIndex,
      );
      _saveParticipantList();
    }
  }

  Future<int> pasteParticipantList() async {
    try {
      final clipboardData = await ParticipantService.getClipboardContent();
      if (clipboardData.isNotEmpty) {
        final participants =
            ParticipantService.parseParticipantList(clipboardData);
        if (participants.isNotEmpty) {
          // Merge with existing participants and remove duplicates
          final existingPeople =
              state.people.toSet(); // Convert to Set for efficient lookup
          final newParticipants = <String>[];

          // Add only participants that don't already exist (case-insensitive)
          for (final participant in participants) {
            final trimmedParticipant = participant.trim();
            if (trimmedParticipant.isNotEmpty &&
                !existingPeople.any((existing) =>
                    existing.toLowerCase() ==
                    trimmedParticipant.toLowerCase())) {
              newParticipants.add(trimmedParticipant);
            }
          }

          if (newParticipants.isNotEmpty) {
            // Combine existing and new participants
            final allParticipants = [...state.people, ...newParticipants];
            final random = Random.secure();
            allParticipants.shuffle(random);

            state = state.copyWith(
              people: allParticipants,
              currentPersonIndex:
                  _nearestActiveIndex(allParticipants, state.absentPeople, 0),
            );
            _saveParticipantList();
          }
          return newParticipants.length; // Return number of participants added
        }
      }
      return 0; // No participants found or added
    } catch (e) {
      // Error will be handled by caller
      await _checkClipboardContent();
      throw Exception('Failed to paste participants');
    }
  }
}

final participantsProvider =
    NotifierProvider<ParticipantsNotifier, ParticipantsState>(
        ParticipantsNotifier.new);
