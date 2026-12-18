import 'dart:convert';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class Comic {
  final String title;
  final String img;
  final String alt;
  final int num;

  Comic(
      {required this.title,
      required this.img,
      required this.alt,
      required this.num});

  factory Comic.fromJson(Map<String, dynamic> json) {
    return Comic(
      title: json['title'],
      img: json['img'],
      alt: json['alt'],
      num: json['num'],
    );
  }
}

Future<Comic> fetchComic() async {
  final weekday = DateTime.now().weekday; // Monday=1, Tuesday=2, etc.
  if (weekday == DateTime.monday ||
      weekday == DateTime.wednesday ||
      weekday == DateTime.friday) {
    // Fetch the latest XKCD comic on Monday, Wednesday, or Friday.
    final response = await http.get(Uri.parse("https://xkcd.com/info.0.json"));
    if (response.statusCode == 200) {
      return Comic.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to load latest comic');
    }
  } else {
    // Otherwise, fetch a random safe-for-work XKCD comic.
    // First, get the latest comic to know the maximum comic number.
    final latestResponse =
        await http.get(Uri.parse("https://xkcd.com/info.0.json"));
    if (latestResponse.statusCode == 200) {
      final latestJson = json.decode(latestResponse.body);
      final maxNum = latestJson['num'];
      // Generate a random comic number between 1 and maxNum.
      final randomComicNum = Random().nextInt(maxNum) + 1;
      final randomResponse = await http
          .get(Uri.parse("https://xkcd.com/$randomComicNum/info.0.json"));
      if (randomResponse.statusCode == 200) {
        return Comic.fromJson(json.decode(randomResponse.body));
      } else {
        throw Exception('Failed to load random comic');
      }
    } else {
      throw Exception('Failed to load latest comic for random selection');
    }
  }
}

class ComicScreen extends StatefulWidget {
  final VoidCallback? onNext;

  const ComicScreen({
    super.key,
    this.onNext,
  });

  @override
  State<ComicScreen> createState() => _ComicScreenState();
}

class _ComicScreenState extends State<ComicScreen> {
  Future<Comic>? _comicFuture;

  @override
  void initState() {
    super.initState();
    _comicFuture = fetchComic();
  }

  void _refreshComic() {
    setState(() {
      _comicFuture = fetchComic();
    });
  }

  void _showImageModal(BuildContext context, Comic comic) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(10),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Close on background tap
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(color: Colors.transparent),
              ),
              // Image and caption container
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.95,
                  maxHeight: MediaQuery.sizeOf(context).height * 0.95,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) => Column(
                    children: [
                      Expanded(child: _ExpandedComicImage(comic: comic)),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: constraints.maxHeight / 3,
                        ),
                        child: ColoredBox(
                          color: Colors.black87,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              comic.alt,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontStyle: FontStyle.italic,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Close button
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    shape: const CircleBorder(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FutureBuilder<Comic>(
      future: _comicFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        } else if (snapshot.hasData) {
          final comic = snapshot.data!;
          return LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  Column(
                    children: [
                      // Title on its own row with normal padding
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          comic.title,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      Expanded(
                        child: Container(
                          width: constraints.maxWidth,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: GestureDetector(
                            onTap: () => _showImageModal(context, comic),
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: Image.network(
                                comic.img,
                                fit: BoxFit.contain,
                                width: constraints.maxWidth - 32,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  return const Center(
                                      child: CircularProgressIndicator());
                                },
                                errorBuilder: (context, error, stackTrace) {
                                  return const Center(
                                      child: Text('Failed to load image'));
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: constraints.maxHeight / 3,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              comic.alt,
                              style: const TextStyle(
                                  fontSize: 14, fontStyle: FontStyle.italic),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                      if (widget.onNext != null) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: OutlinedButton.icon(
                              onPressed: widget.onNext,
                              icon: const Icon(Icons.dashboard_outlined,
                                  size: 16),
                              label: const Text('View CI Dashboard'),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  // Action buttons aligned with title
                  Positioned(
                    top: 16, // Match the top padding of the title
                    right: 16, // Match the horizontal padding
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Copy URL button
                        IconButton(
                          icon: Icon(
                            Icons.link,
                            color: theme.colorScheme.onSurfaceVariant,
                            size: 20,
                          ),
                          tooltip: 'Copy comic URL',
                          style: IconButton.styleFrom(
                            backgroundColor: theme.colorScheme.surface
                                .withValues(alpha: 0.8),
                            padding: const EdgeInsets.all(8),
                          ),
                          onPressed: () {
                            final url = 'https://xkcd.com/${comic.num}/';
                            Clipboard.setData(ClipboardData(text: url));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Comic URL copied to clipboard'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 4),
                        // Refresh button
                        IconButton(
                          icon: Icon(
                            Icons.refresh,
                            color: theme.colorScheme.onSurfaceVariant,
                            size: 20,
                          ),
                          tooltip: 'Refresh comic',
                          style: IconButton.styleFrom(
                            backgroundColor: theme.colorScheme.surface
                                .withValues(alpha: 0.8),
                            padding: const EdgeInsets.all(8),
                          ),
                          onPressed: _refreshComic,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        } else {
          return const Center(child: Text('No data available'));
        }
      },
    );
  }
}

class _ExpandedComicImage extends StatefulWidget {
  const _ExpandedComicImage({required this.comic});

  final Comic comic;

  @override
  State<_ExpandedComicImage> createState() => _ExpandedComicImageState();
}

class _ExpandedComicImageState extends State<_ExpandedComicImage> {
  late final ImageStream _stream;
  late final ImageStreamListener _listener;
  ImageInfo? _image;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // Reuse the preview's NetworkImage cache entry and its decoded dimensions.
    _stream = NetworkImage(widget.comic.img).resolve(ImageConfiguration.empty);
    _listener = ImageStreamListener(
      (image, _) => setState(() {
        _image?.dispose();
        _image = image;
        _failed = false;
      }),
      onError: (_, __) => setState(() => _failed = true),
    );
    _stream.addListener(_listener);
  }

  @override
  void dispose() {
    _stream.removeListener(_listener);
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const Center(
        child:
            Text('Failed to load image', style: TextStyle(color: Colors.white)),
      );
    }

    final image = _image;
    if (image == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final original =
        Size(image.image.width.toDouble(), image.image.height.toDouble());
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        if (viewport.isEmpty) return const SizedBox.shrink();

        final fitted =
            applyBoxFit(BoxFit.contain, original, viewport).destination;
        // Retain the existing zoom range and allow at least one logical pixel
        // per source pixel when an oversized comic starts heavily downscaled.
        final maxScale = max(4.0, original.longestSide / fitted.longestSide);
        return _ComicViewport(
          // Refit when the geometry controlling zoom and panning changes.
          key: ValueKey((viewport, original)),
          viewport: viewport,
          imageRect: Alignment.center.inscribe(fitted, Offset.zero & viewport),
          maxScale: maxScale,
          child: Semantics(
            image: true,
            label: widget.comic.title,
            child: RawImage(
              image: image.image,
              width: viewport.width,
              height: viewport.height,
              fit: BoxFit.contain,
            ),
          ),
        );
      },
    );
  }
}

class _ComicViewport extends StatefulWidget {
  const _ComicViewport({
    super.key,
    required this.viewport,
    required this.imageRect,
    required this.maxScale,
    required this.child,
  });

  final Size viewport;
  final Rect imageRect;
  final double maxScale;
  final Widget child;

  @override
  State<_ComicViewport> createState() => _ComicViewportState();
}

class _ComicViewportState extends State<_ComicViewport> {
  late final _ComicTransformation _transform =
      _ComicTransformation(widget.viewport, widget.imageRect);

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      excludeFromSemantics: true,
      onTapUp: (details) {
        if (!widget.imageRect
            .contains(_transform.toScene(details.localPosition))) {
          Navigator.of(context).pop();
        }
      },
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1,
        maxScale: widget.maxScale,
        child: widget.child,
      ),
    );
  }
}

class _ComicTransformation extends TransformationController {
  _ComicTransformation(this.viewport, this.imageRect);

  final Size viewport;
  final Rect imageRect;

  @override
  set value(Matrix4 matrix) {
    // InteractiveViewer bounds the whole canvas. Also bound the painted comic
    // so dragging into the surrounding letterbox cannot hide it.
    final scale = matrix.getMaxScaleOnAxis();
    final translation = matrix.getTranslation();
    final x = _bound(
        translation.x, imageRect.left, imageRect.right, viewport.width, scale);
    final y = _bound(
        translation.y, imageRect.top, imageRect.bottom, viewport.height, scale);
    super.value = matrix.clone()..setTranslationRaw(x, y, 0);
  }

  double _bound(
      double offset, double start, double end, double extent, double scale) {
    final minimum = extent - end * scale;
    final maximum = -start * scale;
    if (minimum > maximum) return (minimum + maximum) / 2;
    return offset.clamp(minimum, maximum);
  }
}
