import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:standup/main.dart';
import 'package:standup/widgets/people_section.dart';
import 'package:standup/widgets/timer_controls.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Keep the desktop user's saved participants and duration untouched.
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> launch(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    // Allow the asynchronous preference loads to complete without waiting for
    // the comic's external HTTP request or the countdown animation.
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PeopleSection), findsOneWidget);
  }

  Future<void> addMember(WidgetTester tester, String name) async {
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    await tester.enterText(find.byType(TextField), name);
    await tester.tap(find.text('Add Member'));
    await tester.pump();
  }

  testWidgets('manages members, duration, and restores saved settings',
      (tester) async {
    await launch(tester);
    expect(find.text('No team members added'), findsOneWidget);

    await addMember(tester, 'Alice');
    await addMember(tester, 'Bob');
    await addMember(tester, 'alice'); // Duplicate names are case-insensitive.
    expect(find.text('2'), findsOneWidget); // Total members.
    expect(find.text('4 min'), findsOneWidget);
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pump();
    await tester.tap(find.text('60s').last);
    await tester.pump();
    expect(find.text('2 min'), findsOneWidget);

    // Recreate the app and its providers; the settings should load from prefs.
    await tester.pumpWidget(const SizedBox.shrink());
    await launch(tester);
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);
    expect(find.text('2 min'), findsOneWidget);
    expect(find.text('60s'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pump();
    expect(find.text('No team members added'), findsOneWidget);
    expect(find.text('0 min'), findsOneWidget);
  });

  testWidgets('pastes clipboard participants without adding duplicates',
      (tester) async {
    const clipboardText =
        'alice smith <alice@example.com>, Bob Jones <bob@example.com>, '
        'Carol Lee <carol@example.com>';
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        return {'text': clipboardText};
      }
      return null;
    });
    addTearDown(() =>
        messenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await launch(tester);
    await addMember(tester, 'Alice Smith');

    final pasteButton = find.widgetWithIcon(IconButton, Icons.content_paste);
    expect(tester.widget<IconButton>(pasteButton).onPressed, isNotNull);
    await tester.tap(pasteButton);
    await tester.pump();

    expect(find.text('Added 2 new participants'), findsOneWidget);
    expect(find.text('Alice Smith'), findsOneWidget);
    expect(find.text('Bob Jones'), findsOneWidget);
    expect(find.text('Carol Lee'), findsOneWidget);
    expect(find.text('3'), findsOneWidget); // Total members.
    expect(
        (await SharedPreferences.getInstance()).getStringList('participants'),
        containsAll(['Alice Smith', 'Bob Jones', 'Carol Lee']));

    await tester.tap(pasteButton);
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
    expect(
        (await SharedPreferences.getInstance()).getStringList('participants'),
        hasLength(3));
  });

  testWidgets('starts, pauses, switches speakers, and resets the session',
      (tester) async {
    await launch(tester);
    await addMember(tester, 'Alice');
    await addMember(tester, 'Bob');
    await addMember(tester, 'Carol');

    // Choosing a speaker opens the timer without requiring the external comic.
    await tester.tap(find.text('Bob'));
    await tester.pump();
    expect(find.byType(TimerControls), findsOneWidget);
    expect(find.text('Person 2 of 3'), findsOneWidget);
    await tester.tap(find.text('Start Timer'));
    await tester.pump();
    expect(find.text('Pause'), findsOneWidget);

    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(find.text('Start Timer'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.text('Person 3 of 3'), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);

    await tester.tap(find.text('Previous'));
    await tester.pump();
    expect(find.text('Person 2 of 3'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    await tester.pump();
    expect(find.text('Standup Complete!'), findsOneWidget);

    await tester.tap(find.text('Start New Session'));
    await tester.pump();
    expect(find.text('Daily Standup'), findsOneWidget);
    expect(find.byType(TimerControls), findsNothing);
  });
}
