import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:standup/widgets/celebration_screen.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

Future<void> _pump(WidgetTester tester, Widget child,
    {Size size = const Size(1200, 800)}) async {
  await tester.binding.setSurfaceSize(size);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('CelebrationScreen', () {
    testWidgets('shows "Standup Complete!" message', (tester) async {
      await _pump(tester, CelebrationScreen(onResetTimer: () {}));
      expect(find.text('Standup Complete!'), findsOneWidget);
    });

    testWidgets('shows celebration icon', (tester) async {
      await _pump(tester, CelebrationScreen(onResetTimer: () {}));
      expect(find.byIcon(Icons.celebration), findsOneWidget);
    });

    testWidgets('shows encouraging message', (tester) async {
      await _pump(tester, CelebrationScreen(onResetTimer: () {}));
      expect(find.text('Great job everyone! 🎉'), findsOneWidget);
    });

    testWidgets('shows "Start New Session" button', (tester) async {
      await _pump(tester, CelebrationScreen(onResetTimer: () {}));
      expect(find.text('Start New Session'), findsOneWidget);
    });

    testWidgets('calls onResetTimer when button is pressed', (tester) async {
      var called = false;
      await _pump(tester, CelebrationScreen(onResetTimer: () => called = true));
      await tester.tap(find.text('Start New Session'));
      expect(called, isTrue);
    });

    testWidgets('adapts to narrow screen', (tester) async {
      await _pump(tester, CelebrationScreen(onResetTimer: () {}),
          size: const Size(400, 800));
      // Should still render without errors on narrow screen
      expect(find.text('Standup Complete!'), findsOneWidget);
    });
  });
}
