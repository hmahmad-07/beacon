import 'package:beacon/core/extensions/routes.dart';
import 'package:beacon/ui/parc/widgets.dart';
import 'package:flutter/material.dart';

/// Photos full screen, in the app's photo page.
class FullScreenImageViewer extends StatelessWidget implements EdgeToEdge {
  final List<String> images;
  final int initialIndex;

  const FullScreenImageViewer({
    super.key,
    required this.images,
    this.initialIndex = 0,
  });

  @override
  Widget build(BuildContext context) =>
      PhotoView(photos: images, start: initialIndex);
}
