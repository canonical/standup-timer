import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:standup/widgets/add_person_widget.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.binding.setSurfaceSize(const Size(1200, 800));
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('AddPersonWidget', () {
    testWidgets('shows text field with hint', (tester) async {
      await _pump(
          tester,
          AddPersonWidget(
            nameController: TextEditingController(),
            onAddPerson: () {},
            onCancel: () {},
          ));
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Enter team member name'), findsOneWidget);
    });

    testWidgets('shows Add Member button', (tester) async {
      await _pump(
          tester,
          AddPersonWidget(
            nameController: TextEditingController(),
            onAddPerson: () {},
            onCancel: () {},
          ));
      expect(find.text('Add Member'), findsOneWidget);
    });

    testWidgets('shows Cancel button', (tester) async {
      await _pump(
          tester,
          AddPersonWidget(
            nameController: TextEditingController(),
            onAddPerson: () {},
            onCancel: () {},
          ));
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('calls onAddPerson when Add Member is tapped', (tester) async {
      var called = false;
      await _pump(
          tester,
          AddPersonWidget(
            nameController: TextEditingController(),
            onAddPerson: () => called = true,
            onCancel: () {},
          ));
      await tester.tap(find.text('Add Member'));
      expect(called, isTrue);
    });

    testWidgets('calls onCancel when Cancel is tapped', (tester) async {
      var cancelled = false;
      await _pump(
          tester,
          AddPersonWidget(
            nameController: TextEditingController(),
            onAddPerson: () {},
            onCancel: () => cancelled = true,
          ));
      await tester.tap(find.text('Cancel'));
      expect(cancelled, isTrue);
    });

    testWidgets('calls onAddPerson on text field submit', (tester) async {
      var called = false;
      await _pump(
          tester,
          AddPersonWidget(
            nameController: TextEditingController(),
            onAddPerson: () => called = true,
            onCancel: () {},
          ));
      await tester.enterText(find.byType(TextField), 'Alice');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(called, isTrue);
    });

    testWidgets('shows entered text in the text field', (tester) async {
      final controller = TextEditingController();
      await _pump(
          tester,
          AddPersonWidget(
            nameController: controller,
            onAddPerson: () {},
            onCancel: () {},
          ));
      await tester.enterText(find.byType(TextField), 'Alice');
      await tester.pumpAndSettle();
      expect(find.text('Alice'), findsOneWidget);
    });
  });
}
