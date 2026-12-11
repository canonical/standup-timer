import 'package:circular_countdown_timer/circular_countdown_timer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:standup/comic.dart';
import 'package:standup/providers/workflows_provider.dart';
import 'package:standup/screens/dashboard_screen.dart';
import 'package:standup/widgets/circular_timer.dart';
import 'package:standup/widgets/horizontal_timer.dart';
import 'package:standup/widgets/timer_section.dart';
import 'package:yaru/yaru.dart';

// Settled, no-op provider override so DashboardScreen builds without
// touching the filesystem.
class _FakeWorkflowsNotifier extends WorkflowsNotifier {
  @override
  WorkflowsState build() => const WorkflowsState(isLoading: false);
}

Widget _wrap(Widget child) => ProviderScope(
      overrides: [workflowsProvider.overrideWith(_FakeWorkflowsNotifier.new)],
      child: MaterialApp(home: Scaffold(body: child)),
    );

// Builds a TimerSection with sensible defaults; only override what matters.
TimerSection _section({
  List<String> people = const [],
  int currentPersonIndex = 0,
  bool isRunning = false,
  int duration = 120,
  bool hasElapsedTime = false,
}) =>
    TimerSection(
      controller: CountDownController(),
      duration: duration,
      isRunning: isRunning,
      currentPersonIndex: currentPersonIndex,
      people: people,
      hasElapsedTime: hasElapsedTime,
      onToggleTimer: () {},
      onResetTimer: () {},
      onPreviousPerson: () {},
      onNextPerson: () {},
      onPersonSelected: (_) {},
      onTimerComplete: () {},
    );

void main() {
  group('Timer typography', () {
    for (final theme in [yaruLight, yaruDark]) {
      for (final horizontal in [false, true]) {
        testWidgets(
            '${horizontal ? 'horizontal' : 'circular'} countdown uses Ubuntu in ${theme.brightness.name} mode',
            (tester) async {
          final controller = CountDownController();
          await tester.pumpWidget(ProviderScope(
            child: MaterialApp(
              theme: theme,
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 400,
                    height: 400,
                    child: horizontal
                        ? HorizontalTimer(
                            controller: controller,
                            duration: 120,
                            onComplete: () {},
                          )
                        : CircularTimer(
                            controller: controller,
                            duration: 120,
                            hasElapsedTime: false,
                            isRunning: false,
                            onComplete: () {},
                          ),
                  ),
                ),
              ),
            ),
          ));

          void expectUbuntuCountdown(String time) {
            final text = tester.widget<Text>(find.text(time));
            final style = text.style!;
            expect(style.fontFamily, 'packages/yaru/Ubuntu');
            expect(style.fontWeight, FontWeight.bold);
            expect(style.color, theme.colorScheme.onSurface);
            expect(style.fontSize, horizontal ? 24 : 42);
          }

          expectUbuntuCountdown('02:00');
          controller.start();
          await tester.pump();
          await tester.pump(const Duration(seconds: 2));
          expectUbuntuCountdown('01:58');
          controller.pause();
          await tester.pump(const Duration(seconds: 2));
          expectUbuntuCountdown('01:58');
        });
      }
    }
  });

  group('TimerSection pre-start flow', () {
    testWidgets('shows ComicScreen in initial state with no participants',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(_section()));
      await tester.pump();
      expect(find.byType(ComicScreen), findsOneWidget);
      expect(find.byType(DashboardScreen), findsNothing);
    });

    testWidgets('shows ComicScreen in initial state with participants',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(_section(people: ['Alice', 'Bob'])));
      await tester.pump();
      expect(find.byType(ComicScreen), findsOneWidget);
      expect(find.byType(DashboardScreen), findsNothing);
    });

    testWidgets('shows timer UI (not ComicScreen) when timer is running',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        isRunning: true,
        hasElapsedTime: true, // mid-run
      )));
      await tester.pump();
      expect(find.byType(ComicScreen), findsNothing);
      expect(find.byType(DashboardScreen), findsNothing);
    });

    testWidgets('shows ComicScreen again after timer returns to initial state',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));

      // Pump with timer running (non-initial state).
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        isRunning: true,
        hasElapsedTime: true,
      )));
      await tester.pump();
      expect(find.byType(ComicScreen), findsNothing);

      // Reset to initial state.
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        isRunning: false,
        hasElapsedTime: false, // back to full duration
      )));
      await tester.pump();
      expect(find.byType(ComicScreen), findsOneWidget);
    });
  });

  group('TimerSection header', () {
    testWidgets('shows "Daily Standup" title in pre-start state',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester
          .pumpWidget(_wrap(_section(people: ['Alice', 'Bob', 'Carol'])));
      await tester.pump();
      expect(find.text('Daily Standup'), findsOneWidget);
      expect(find.text('Alice'), findsNothing);
    });

    testWidgets('shows participant count in pre-start state', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester
          .pumpWidget(_wrap(_section(people: ['Alice', 'Bob', 'Carol'])));
      await tester.pump();
      expect(find.text('3 participants'), findsOneWidget);
    });

    testWidgets('shows current person name while timer is running',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        isRunning: true,
        hasElapsedTime: true,
      )));
      await tester.pump();
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Daily Standup'), findsNothing);
    });
  });

  group('Timer section', () {
    testWidgets(
        'shows Start Timer then Pause when widget rebuild with different isRunning value',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        isRunning: false,
        hasElapsedTime: true,
      )));
      expect(find.text('Start Timer'), findsOneWidget);
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        isRunning: true,
        hasElapsedTime: true,
      )));
      expect(find.text('Pause'), findsOneWidget);
    });

    testWidgets('''
      show Pause, Start Timer, then Pause again
      when widget rebuild with few different isRunning value
      and different hasElapsedTime value
      ''', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        isRunning: true,
        duration: 120,
        hasElapsedTime: false,
      )));
      expect(find.text('Pause'), findsOneWidget);
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        isRunning: false,
        duration: 120,
        hasElapsedTime: true,
      )));
      expect(find.text('Start Timer'), findsOneWidget);
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        isRunning: true,
        duration: 120,
        hasElapsedTime: true,
      )));
      expect(find.text('Pause'), findsOneWidget);
    });

    testWidgets('''
      shows Pause when timer is running and
      no change if widget rebuild with the same isRunning value
      and different hasElapsedTime value
      ''', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        isRunning: true,
        hasElapsedTime: false,
      )));
      expect(find.text('Pause'), findsOneWidget);
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        isRunning: true,
        hasElapsedTime: true,
      )));
      expect(find.text('Pause'), findsOneWidget);
    });
  });

  group('TimerSection pre-start view toggle', () {
    testWidgets('shows ComicScreen by type when in initial state',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(_section()));
      await tester.pumpAndSettle();

      // ComicScreen should be in the widget tree (even if fetching fails)
      expect(find.byType(ComicScreen), findsOneWidget);
      expect(find.byType(DashboardScreen), findsNothing);
    });

    testWidgets('shows ComicScreen when all done and past last person',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));

      // When currentPersonIndex >= people.length, showComic is true
      // (pre-start view defaults to comic)
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        currentPersonIndex: 2, // past the last person
        isRunning: false,
        hasElapsedTime: false,
      )));
      await tester.pumpAndSettle();

      // showComic is true, _preStartView defaults to comic → ComicScreen
      expect(find.byType(ComicScreen), findsOneWidget);
      expect(find.byType(DashboardScreen), findsNothing);
    });

    testWidgets(
        'resets preStartView to comic when timer returns to initial state',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));

      // Start with timer running (non-initial)
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice'],
        isRunning: true,
        hasElapsedTime: true,
      )));
      await tester.pumpAndSettle();

      // Switch back to initial state - should show comic again
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice'],
        isRunning: false,
        hasElapsedTime: false,
      )));
      await tester.pumpAndSettle();

      expect(find.byType(ComicScreen), findsOneWidget);
    });
  });

  group('TimerSection controls', () {
    testWidgets('shows previous and next navigation buttons', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(_section(
        people: ['Alice', 'Bob'],
        isRunning: true,
        hasElapsedTime: true,
      )));
      await tester.pumpAndSettle();
      expect(find.text('Previous'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
    });

    testWidgets('calls onPreviousPerson when previous button tapped',
        (tester) async {
      var called = false;
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(TimerSection(
        controller: CountDownController(),
        duration: 120,
        isRunning: true,
        currentPersonIndex: 1,
        people: ['Alice', 'Bob'],
        hasElapsedTime: true,
        onToggleTimer: () {},
        onResetTimer: () {},
        onPreviousPerson: () => called = true,
        onNextPerson: () {},
        onPersonSelected: (_) {},
        onTimerComplete: () {},
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Previous'));
      expect(called, isTrue);
    });

    testWidgets('calls onNextPerson when next button tapped', (tester) async {
      var called = false;
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(TimerSection(
        controller: CountDownController(),
        duration: 120,
        isRunning: true,
        currentPersonIndex: 0,
        people: ['Alice', 'Bob'],
        hasElapsedTime: true,
        onToggleTimer: () {},
        onResetTimer: () {},
        onPreviousPerson: () {},
        onNextPerson: () => called = true,
        onPersonSelected: (_) {},
        onTimerComplete: () {},
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      expect(called, isTrue);
    });

    testWidgets('calls onToggleTimer when pause/start button tapped',
        (tester) async {
      var toggled = false;
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(TimerSection(
        controller: CountDownController(),
        duration: 120,
        isRunning: true,
        currentPersonIndex: 0,
        people: ['Alice', 'Bob'],
        hasElapsedTime: true,
        onToggleTimer: () => toggled = true,
        onResetTimer: () {},
        onPreviousPerson: () {},
        onNextPerson: () {},
        onPersonSelected: (_) {},
        onTimerComplete: () {},
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pause'));
      expect(toggled, isTrue);
    });

    testWidgets('calls onResetTimer when reset button tapped', (tester) async {
      var reset = false;
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(TimerSection(
        controller: CountDownController(),
        duration: 120,
        isRunning: true,
        currentPersonIndex: 0,
        people: ['Alice', 'Bob'],
        hasElapsedTime: true,
        onToggleTimer: () {},
        onResetTimer: () => reset = true,
        onPreviousPerson: () {},
        onNextPerson: () {},
        onPersonSelected: (_) {},
        onTimerComplete: () {},
      )));
      await tester.pumpAndSettle();
      // The reset button shows "Reset" text with a refresh icon
      expect(find.text('Reset'), findsOneWidget);
      await tester.tap(find.text('Reset'));
      expect(reset, isTrue);
    });

    testWidgets('toggle button shows Start when paused', (tester) async {
      var toggled = false;
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(TimerSection(
        controller: CountDownController(),
        duration: 120,
        isRunning: false,
        currentPersonIndex: 0,
        people: ['Alice', 'Bob'],
        hasElapsedTime: true,
        onToggleTimer: () => toggled = true,
        onResetTimer: () {},
        onPreviousPerson: () {},
        onNextPerson: () {},
        onPersonSelected: (_) {},
        onTimerComplete: () {},
      )));
      await tester.pumpAndSettle();
      expect(find.text('Start Timer'), findsOneWidget);
      await tester.tap(find.text('Start Timer'));
      expect(toggled, isTrue);
    });
  });

  group('TimerSection when running', () {
    testWidgets('shows the current person name as header', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(TimerSection(
        controller: CountDownController(),
        duration: 120,
        isRunning: true,
        currentPersonIndex: 0,
        people: ['Alice', 'Bob', 'Carol'],
        hasElapsedTime: true,
        showTeamMembersHeader: false,
        onToggleTimer: () {},
        onResetTimer: () {},
        onPreviousPerson: () {},
        onNextPerson: () {},
        onPersonSelected: (_) {},
        onTimerComplete: () {},
      )));
      await tester.pumpAndSettle();
      expect(find.text('Alice'), findsOneWidget);
    });

    testWidgets(
        'keeps the countdown when people before the speaker change, '
        'restarts it when the speaker changes', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      final controller = CountDownController();
      Widget build(List<String> people, int index) => _wrap(TimerSection(
            controller: controller,
            duration: 120,
            isRunning: true,
            currentPersonIndex: index,
            people: people,
            hasElapsedTime: true,
            onToggleTimer: () {},
            onResetTimer: () {},
            onPreviousPerson: () {},
            onNextPerson: () {},
            onPersonSelected: (_) {},
            onTimerComplete: () {},
          ));

      await tester.pumpWidget(build(['Alice', 'Carol'], 1));
      final timerState = tester.state(find.byType(CircularTimer));

      // Bob is back in the meeting, so Carol moves from position 1 to 2
      await tester.pumpWidget(build(['Alice', 'Bob', 'Carol'], 2));
      expect(tester.state(find.byType(CircularTimer)), same(timerState));

      await tester.pumpWidget(build(['Alice', 'Bob', 'Carol'], 1));
      expect(tester.state(find.byType(CircularTimer)), isNot(same(timerState)));
    });

    testWidgets('TimerSection builds without errors with no participants',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      // With no people and timer in initial state, it shows ComicScreen
      await tester.pumpWidget(_wrap(TimerSection(
        controller: CountDownController(),
        duration: 120,
        isRunning: false,
        currentPersonIndex: 0,
        people: const [],
        hasElapsedTime: false,
        onToggleTimer: () {},
        onResetTimer: () {},
        onPreviousPerson: () {},
        onNextPerson: () {},
        onPersonSelected: (_) {},
        onTimerComplete: () {},
      )));
      await tester.pumpAndSettle();
      expect(find.byType(ComicScreen), findsOneWidget);
    });
  });
}
