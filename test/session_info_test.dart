import 'package:circular_countdown_timer/circular_countdown_timer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:standup/widgets/session_info.dart';
import 'package:standup/providers/timer_provider.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

class _FakeTimerNotifier extends TimerNotifier {
  _FakeTimerNotifier({this.fakeDuration = 120});

  final int fakeDuration;

  @override
  TimerState build() => TimerState(
        controller: CountDownController(),
        duration: fakeDuration,
        isRunning: false,
        currentTime: fakeDuration,
      );
}

Widget _wrap(Widget child, {int duration = 120}) => ProviderScope(
      overrides: [
        timerProvider
            .overrideWith(() => _FakeTimerNotifier(fakeDuration: duration))
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    );

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('SessionInfo', () {
    testWidgets('shows "Session Info" title', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester
          .pumpWidget(_wrap(SessionInfo(people: ['Alice', 'Bob', 'Carol'])));
      await tester.pumpAndSettle();
      expect(find.text('Session Info'), findsOneWidget);
    });

    testWidgets('shows total members count', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester
          .pumpWidget(_wrap(SessionInfo(people: ['Alice', 'Bob', 'Carol'])));
      await tester.pumpAndSettle();
      expect(find.text('Total members:'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('shows total members count of 0', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(SessionInfo(people: const [])));
      await tester.pumpAndSettle();
      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('shows expected duration', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(
          _wrap(SessionInfo(people: ['Alice', 'Bob', 'Carol']), duration: 60));
      await tester.pumpAndSettle();
      expect(find.text('Expected duration:'), findsOneWidget);
      // 3 people × 1 min each = 3 min
      expect(find.text('3 min'), findsOneWidget);
    });

    testWidgets('shows expected duration with 0 people', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(SessionInfo(people: const [])));
      await tester.pumpAndSettle();
      expect(find.text('0 min'), findsOneWidget);
    });

    testWidgets('shows time per person', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester
          .pumpWidget(_wrap(SessionInfo(people: ['Alice']), duration: 120));
      await tester.pumpAndSettle();
      expect(find.text('Time per person:'), findsOneWidget);
      expect(find.text('120s'), findsOneWidget);
    });

    testWidgets('collapsed by default - does not show timer config',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(SessionInfo(people: ['Alice'])));
      await tester.pumpAndSettle();
      expect(find.text('Timer Configuration'), findsNothing);
    });

    testWidgets('expands to show timer configuration on tap', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(SessionInfo(people: ['Alice'])));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.expand_more));
      await tester.pumpAndSettle();

      expect(find.text('Timer Configuration'), findsOneWidget);
      expect(find.byIcon(Icons.expand_less), findsOneWidget);
    });

    testWidgets('collapses after tapping expand icon again', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(_wrap(SessionInfo(people: ['Alice'])));
      await tester.pumpAndSettle();

      // Expand
      await tester.tap(find.byIcon(Icons.expand_more));
      await tester.pumpAndSettle();
      expect(find.text('Timer Configuration'), findsOneWidget);

      // Collapse
      await tester.tap(find.byIcon(Icons.expand_less));
      await tester.pumpAndSettle();
      expect(find.text('Timer Configuration'), findsNothing);
    });

    testWidgets('shows all duration options when expanded', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester
          .pumpWidget(_wrap(SessionInfo(people: ['Alice']), duration: 90));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.expand_more));
      await tester.pumpAndSettle();

      // Check all default duration options are displayed
      // Note: "90s" may appear twice (time per person + option), others once
      const options = ['30s', '60s', '90s', '120s', '180s', '300s', '600s'];
      for (final option in options) {
        expect(find.text(option), findsAtLeastNWidgets(1));
      }
    });

    testWidgets('tapping a duration option changes it', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester
          .pumpWidget(_wrap(SessionInfo(people: ['Alice']), duration: 120));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.expand_more));
      await tester.pumpAndSettle();

      // Tap the 60s option
      await tester.tap(find.text('60s'));
      await tester.pumpAndSettle();
      // Verify it still shows after tap (the widget rebuilt fine)
      expect(find.text('Session Info'), findsOneWidget);
    });

    testWidgets('shows info with many participants and long duration',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      final manyPeople = List.generate(10, (i) => 'Person $i');
      await tester
          .pumpWidget(_wrap(SessionInfo(people: manyPeople), duration: 300));
      await tester.pumpAndSettle();

      expect(find.text('Total members:'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('300s'), findsOneWidget);
      // 10 people * 5 min = 50 min
      expect(find.text('50 min'), findsOneWidget);
    });
  });
}
