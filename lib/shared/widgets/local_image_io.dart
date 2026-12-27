import 'dart:io';

import 'package:flutter/material.dart';

Widget? buildLocalFileImage({
  required String path,
  double? width,
  double? height,
  required BoxFit fit,
  FilterQuality filterQuality = FilterQuality.low,
  int? cacheWidth,
  required Widget fallback,
  required bool fadeIn,
  required Duration fadeDuration,
}) {
  if (path.trim().isEmpty) return null;
  return Image.file(
    File(path),
    width: width,
    height: height,
    fit: fit,
    filterQuality: filterQuality,
    cacheWidth: cacheWidth,
    gaplessPlayback: true,
    frameBuilder: fadeIn
        ? (context, image, frame, syncLoaded) {
            if (syncLoaded) return image;
            return AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: fadeDuration,
              curve: Curves.easeOut,
              child: image,
            );
          }
        : null,
    errorBuilder: (_, _, _) => fallback,
  );
}
