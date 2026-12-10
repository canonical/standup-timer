import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:standup/services/participant_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ParticipantService', () {
    group('clipboard', () {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      String? clipboardText;
      bool readFails = false;

      setUp(() {
        clipboardText = null;
        readFails = false;
        messenger.setMockMethodCallHandler(SystemChannels.platform,
            (call) async {
          expect(call.method, 'Clipboard.getData');
          expect(call.arguments, Clipboard.kTextPlain);
          if (readFails) {
            throw PlatformException(code: 'clipboard-unavailable');
          }
          return clipboardText == null ? null : {'text': clipboardText};
        });
      });

      tearDown(() {
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });

      test('reads plain text from the platform clipboard', () async {
        clipboardText = 'Alice <alice@example.com>';
        expect(await ParticipantService.getClipboardContent(), clipboardText);
        expect(await ParticipantService.hasValidClipboardContent(), isTrue);
      });

      test('rejects clipboard text without participant addresses', () async {
        clipboardText = 'No email addresses here';
        expect(await ParticipantService.hasValidClipboardContent(), isFalse);
      });

      test('handles empty and unavailable clipboards', () async {
        expect(await ParticipantService.getClipboardContent(), isEmpty);
        expect(await ParticipantService.hasValidClipboardContent(), isFalse);

        readFails = true;
        expect(await ParticipantService.getClipboardContent(), isEmpty);
        expect(await ParticipantService.hasValidClipboardContent(), isFalse);
      });
    });

    group('parseParticipantList', () {
      test('parses single line email list correctly', () {
        const input =
            'John Doe <john@example.com>, Jane Smith <jane@example.com>';
        final result = ParticipantService.parseParticipantList(input);
        expect(result, equals(['John Doe', 'Jane Smith']));
      });

      test('parses complex multiline email list with irregular whitespace', () {
        const input = '''Adam Malinowski <adam.malinowski@canonical.com>, Szu 
  Liang 
    Ho
       
          <dio.he@canonical.com>, Douglas Chiang <douglas.chiang@canonical.com>, Fernando Bravo Hernández <fernando.bravo.hernandez@canonical.com>, Gennadii 
  Tuzov 
          <gennadii.tuzov@canonical.com>, George Boukeas <george.boukeas@canonical.com>, Kevin Yeh <kevin.yeh@canonical.com>, Massimiliano Girardi 
          <massimiliano.girardi@canonical.com>, Mengmeng Tang <meng.tang@canonical.com>, Nadzeya Hutsko <nadzeya.hutsko@canonical.com>, Nancy Chen 
          <nancy.chen@canonical.com>, Omar Abou Selo <omar.selo@canonical.com>, Paolo Gentili <paolo.gentili@canonical.com>, Pierre Equoy <pierre.equoy@canonical.com>''';

        final result = ParticipantService.parseParticipantList(input);
        final expected = [
          'Adam Malinowski',
          'Szu Liang Ho',
          'Douglas Chiang',
          'Fernando Bravo Hernández',
          'Gennadii Tuzov',
          'George Boukeas',
          'Kevin Yeh',
          'Massimiliano Girardi',
          'Mengmeng Tang',
          'Nadzeya Hutsko',
          'Nancy Chen',
          'Omar Abou Selo',
          'Paolo Gentili',
          'Pierre Equoy'
        ];

        expect(result, equals(expected));
      });

      test('handles names with extra whitespace and newlines', () {
        const input = '''John  
  Smith   <john@example.com>, 
  Jane
    Doe
      <jane@example.com>''';

        final result = ParticipantService.parseParticipantList(input);
        expect(result, equals(['John Smith', 'Jane Doe']));
      });

      test('returns empty list for invalid input', () {
        const input = 'No email addresses here';
        final result = ParticipantService.parseParticipantList(input);
        expect(result, isEmpty);
      });

      test('handles empty input', () {
        const input = '';
        final result = ParticipantService.parseParticipantList(input);
        expect(result, isEmpty);
      });

      test('handles mixed valid and invalid entries', () {
        const input =
            'John Doe <john@example.com>, Invalid Entry, Jane Smith <jane@example.com>';
        final result = ParticipantService.parseParticipantList(input);
        expect(result, equals(['John Doe', 'Jane Smith']));
      });

      test('handles names with special characters', () {
        const input =
            'José María <jose@example.com>, François Müller <francois@example.com>';
        final result = ParticipantService.parseParticipantList(input);
        expect(result, equals(['José María', 'François Müller']));
      });
    });
  });
}
