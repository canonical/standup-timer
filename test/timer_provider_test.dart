import 'package:circular_countdown_timer/circular_countdown_timer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:standup/providers/timer_provider.dart';

// ── Fake notifier ─────────────────────────────────────────────────────────────

class _FakeTimerNotifier extends TimerNotifier {
  @override
  TimerState build() {
    state = TimerState(
      controller: CountDownController(),
      duration: 120,
      isRunning: false,
      currentTime: 120,
    );
    return state;
  }
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('TimerNotifier', () {
    late ProviderContainer container;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      container = ProviderContainer(
        overrides: [timerProvider.overrideWith(_FakeTimerNotifier.new)],
      );
      addTearDown(container.dispose);
    });

    TimerState readState() => container.read(timerProvider);
    TimerNotifier notifier() => container.read(timerProvider.notifier);

    group('initial state', () {
      test('has default duration of 120 seconds', () {
        expect(readState().duration, 120);
      });

      test('is not running', () {
        expect(readState().isRunning, isFalse);
      });

      test('current time equals duration', () {
        expect(readState().currentTime, 120);
      });

      test('has a controller', () {
        expect(readState().controller, isNotNull);
      });
    });

    group('toggleTimer', () {
      test('starts the timer when paused', () {
        notifier().toggleTimer();
        expect(readState().isRunning, isTrue);
      });

      test('pauses the timer when running', () {
        notifier().toggleTimer();
        notifier().toggleTimer();
        expect(readState().isRunning, isFalse);
      });
    });

    group('resetTimer', () {
      test('stops the timer and resets current time to duration', () {
        notifier().setDuration(60);
        notifier().toggleTimer(); // start
        notifier().resetTimer();
        expect(readState().isRunning, isFalse);
        expect(readState().currentTime, 60);
      });
    });

    group('restartTimer', () {
      test('restarts the timer and keeps it running if it was running', () {
        notifier().setDuration(60);
        notifier().toggleTimer(); // start it
        notifier().restartTimer();
        expect(readState().currentTime, 60);
        expect(readState().isRunning, isTrue);
      });

      test('restarts the timer and keeps it paused if it was paused', () {
        notifier().setDuration(60);
        notifier().restartTimer();
        expect(readState().currentTime, 60);
        expect(readState().isRunning, isFalse);
      });
    });

    group('updateCurrentTime', () {
      test('updates the current time', () {
        notifier().updateCurrentTime(50);
        expect(readState().currentTime, 50);
      });

      test('can set to 0', () {
        notifier().updateCurrentTime(0);
        expect(readState().currentTime, 0);
      });
    });

    group('setRunning', () {
      test('sets running to true', () {
        notifier().setRunning(true);
        expect(readState().isRunning, isTrue);
      });

      test('sets running to false', () {
        notifier().setRunning(true);
        notifier().setRunning(false);
        expect(readState().isRunning, isFalse);
      });
    });

    group('setDuration', () {
      test('changes the duration', () {
        notifier().setDuration(300);
        expect(readState().duration, 300);
      });

      test('resets current time to new duration', () {
        notifier().setDuration(60);
        expect(readState().currentTime, 60);
      });

      test('stops the timer', () {
        notifier().toggleTimer(); // start it
        notifier().setDuration(90);
        expect(readState().isRunning, isFalse);
      });

      test('handles multiple different durations', () {
        notifier().setDuration(30);
        expect(readState().duration, 30);
        notifier().setDuration(600);
        expect(readState().duration, 600);
        notifier().setDuration(120);
        expect(readState().duration, 120);
      });
    });

    group('TimerState.copyWith', () {
      test('returns new instance with updated duration', () {
        final state = TimerState(
          controller: CountDownController(),
          duration: 120,
          isRunning: false,
          currentTime: 120,
        );
        final updated = state.copyWith(duration: 300);
        expect(updated.duration, 300);
        expect(updated.currentTime, 120);
      });

      test('returns new instance with updated isRunning', () {
        final state = TimerState(
          controller: CountDownController(),
          duration: 120,
          isRunning: false,
          currentTime: 120,
        );
        final updated = state.copyWith(isRunning: true);
        expect(updated.isRunning, isTrue);
        expect(updated.duration, 120);
      });

      test('returns new instance with updated currentTime', () {
        final state = TimerState(
          controller: CountDownController(),
          duration: 120,
          isRunning: false,
          currentTime: 120,
        );
        final updated = state.copyWith(currentTime: 50);
        expect(updated.currentTime, 50);
        expect(updated.duration, 120);
      });

      test('does not mutate original', () {
        final state = TimerState(
          controller: CountDownController(),
          duration: 120,
          isRunning: false,
          currentTime: 120,
        );
        state.copyWith(duration: 300);
        expect(state.duration, 120);
      });
    });
  });
}
