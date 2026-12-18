import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:standup/comic.dart';

const _imageUrl = 'https://example.com/comic.png';
const _preview = 'Fixture comic';

Future<void> _openComic(
  WidgetTester tester,
  ImageStreamCompleter image, {
  String caption = 'Fixture caption',
}) async {
  const provider = NetworkImage(_imageUrl);
  final cache = PaintingBinding.instance.imageCache;
  cache.putIfAbsent(provider, () => image);
  addTearDown(() => cache.evict(provider));

  // Also serve the metadata lookup used before selecting a random comic.
  final client = MockClient((_) async => http.Response(
        jsonEncode({
          'title': _preview,
          'alt': caption,
          'img': _imageUrl,
          'num': 1,
        }),
        200,
      ));
  await http.runWithClient(
    () => tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ComicScreen())),
    ),
    () => client,
  );
  await tester.pump();
  await tester.pump();
  await tester.tap(find.byType(Image));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
}

Future<ImageStreamCompleter> _fixture(
  WidgetTester tester,
  int width,
  int height,
) async {
  final image = (await tester.runAsync(
    () => createTestImage(width: width, height: height, cache: false),
  ))!;
  return OneFrameImageStreamCompleter(
    Future.value(ImageInfo(image: image)),
  );
}

Finder get _viewer => find.byType(InteractiveViewer);

Rect _paintedComic(WidgetTester tester) {
  final raw = find.descendant(of: _viewer, matching: find.byType(RawImage));
  final render = tester.renderObject<RenderImage>(raw);
  final image = render.image!;
  final fit = applyBoxFit(
    render.fit ?? BoxFit.scaleDown,
    Size(image.width.toDouble(), image.height.toDouble()),
    render.size,
  );
  final destination = Alignment.center.inscribe(
    fit.destination,
    Offset.zero & render.size,
  );
  return Rect.fromPoints(
    render.localToGlobal(destination.topLeft),
    render.localToGlobal(destination.bottomRight),
  );
}

Future<void> _zoomIn(WidgetTester tester) async {
  final pointer = TestPointer(1, PointerDeviceKind.mouse);
  pointer.hover(tester.getCenter(_viewer));
  await tester.sendEventToBinding(pointer.scroll(const Offset(0, -3000)));
  await tester.pump();
}

Future<void> _pan(WidgetTester tester, Offset delta) async {
  final gesture = await tester.startGesture(
    tester.getCenter(_viewer),
    kind: PointerDeviceKind.mouse,
  );
  // Cross the gesture recognizer's drag threshold before moving the comic.
  await gesture.moveBy(delta / delta.distance * 30);
  await gesture.moveBy(delta);
  await gesture.up();
  await tester.pump();
}

class _PendingImage extends ImageStreamCompleter {
  void fail() =>
      reportError(exception: StateError('Fixture image is unavailable'));
}

void main() {
  for (final (width, height) in [
    (600, 400),
    (350, 600),
    (80, 60),
    (1800, 1600)
  ]) {
    testWidgets('$width × $height comic initially fits without distortion',
        (tester) async {
      await _openComic(tester, await _fixture(tester, width, height));
      final viewport = tester.getRect(_viewer);
      final comic = _paintedComic(tester);
      final fit = applyBoxFit(
        BoxFit.contain,
        Size(width.toDouble(), height.toDouble()),
        viewport.size,
      );
      expect(comic.width, closeTo(fit.destination.width, 0.01));
      expect(comic.height, closeTo(fit.destination.height, 0.01));
      expect((comic.center - viewport.center).distance, lessThan(0.01));

      await _zoomIn(tester);
      final zoomed = _paintedComic(tester);
      expect(zoomed.width, closeTo(comic.width * 4, 0.01));
      expect(zoomed.height, closeTo(comic.height * 4, 0.01));

      if (width == 1800) {
        // A comic that outgrows both axes can reach opposite corners.
        await _pan(tester, const Offset(4000, 4000));
        expect((_paintedComic(tester).topLeft - viewport.topLeft).distance,
            lessThan(0.1));
        await _pan(tester, const Offset(-4000, -4000));
        expect(
            (_paintedComic(tester).bottomRight - viewport.bottomRight).distance,
            lessThan(0.1));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('long caption scrolls while the resized comic can still zoom',
      (tester) async {
    final caption = List.filled(100, 'A long fixture caption.').join(' ');
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _openComic(tester, await _fixture(tester, 160, 5000),
        caption: caption);
    await _zoomIn(tester);

    await tester.binding.setSurfaceSize(const Size(390, 280));
    await tester.pump();
    final viewport = tester.getRect(_viewer);
    expect(viewport.height, greaterThan(170));
    expect(_paintedComic(tester).height, closeTo(viewport.height, 0.01));

    final captionScroll = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(captionScroll).position;
    expect(position.maxScrollExtent, greaterThan(0));
    await tester.drag(
        captionScroll, Offset(0, -position.maxScrollExtent - 100));
    expect(position.pixels, closeTo(position.maxScrollExtent, 0.01));
    await _zoomIn(tester);
    expect(_paintedComic(tester).height, closeTo(5000, 0.01));
    await _pan(tester, const Offset(0, -6000));
    expect(_paintedComic(tester).bottom, closeTo(viewport.bottom, 0.1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('expanded image shows loading and handles failures',
      (tester) async {
    final image = _PendingImage();
    await _openComic(tester, image);
    final dialog = find.byType(Dialog);
    expect(
        find.descendant(
          of: dialog,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget);
    image.fail();
    await tester.pump();
    expect(
        find.descendant(
          of: dialog,
          matching: find.text('Failed to load image'),
        ),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final dismissal in ['close', 'barrier', 'letterbox', 'escape']) {
    testWidgets('dismisses the expanded comic with $dismissal', (tester) async {
      await _openComic(tester, await _fixture(tester, 350, 600));
      switch (dismissal) {
        case 'close':
          await tester.tap(find.byTooltip('Close'));
        case 'barrier':
          await tester.tapAt(const Offset(1, 200));
        case 'letterbox':
          final viewport = tester.getRect(_viewer);
          await tester.tapAt(Offset(viewport.left + 2, viewport.center.dy));
        case 'escape':
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      }
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text(_preview), findsOneWidget);
    });
  }

  for (final (width, height) in [(160, 5000), (7000, 180)]) {
    testWidgets('$width × $height comic zooms to native reading size',
        (tester) async {
      await _openComic(tester, await _fixture(tester, width, height));

      final initial = _paintedComic(tester);
      final viewport = tester.getRect(_viewer);
      expect(initial.width / initial.height, closeTo(width / height, 0.001));
      expect(initial.width, lessThanOrEqualTo(viewport.width + 0.01));
      expect(initial.height, lessThanOrEqualTo(viewport.height + 0.01));

      await _zoomIn(tester);
      final zoomed = _paintedComic(tester);
      expect(zoomed.width, greaterThanOrEqualTo(width - 0.01));
      expect(zoomed.height, greaterThanOrEqualTo(height - 0.01));

      final vertical = height > width;
      final across = vertical ? const Offset(8000, 0) : const Offset(0, 8000);
      await _pan(tester, across);
      final acrossComic = _paintedComic(tester);
      expect(vertical ? acrossComic.center.dx : acrossComic.center.dy,
          closeTo(vertical ? viewport.center.dx : viewport.center.dy, 0.1));
      final drag = vertical ? const Offset(0, 8000) : const Offset(8000, 0);
      await _pan(tester, drag);
      final start = _paintedComic(tester);
      expect(vertical ? start.top : start.left,
          closeTo(vertical ? viewport.top : viewport.left, 0.1));
      await _pan(tester, -drag);
      final end = _paintedComic(tester);
      expect(vertical ? end.bottom : end.right,
          closeTo(vertical ? viewport.bottom : viewport.right, 0.1));
      expect(tester.takeException(), isNull);
    });
  }
}
