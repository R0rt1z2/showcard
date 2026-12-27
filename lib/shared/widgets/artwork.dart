import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/showcard_tokens.dart';
import 'image_ref.dart';
import 'local_image_stub.dart' if (dart.library.io) 'local_image_io.dart';

class Artwork extends StatelessWidget {
  const Artwork({
    this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 0,
    this.fallbackIcon = Icons.image_outlined,
    this.fallbackLabel,
    this.seed = 0,
    this.fadeIn = true,
    this.cacheWidth,
    this.filterQuality = FilterQuality.low,
    super.key,
  });

  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  final IconData fallbackIcon;
  final String? fallbackLabel;
  final int seed;
  final bool fadeIn;

  final int? cacheWidth;
  final FilterQuality filterQuality;

  static final LinkedHashMap<String, Uint8List> _dataCache = LinkedHashMap();

  static Uint8List? _decodeDataUri(String ref) {
    final cached = _dataCache.remove(ref);
    if (cached != null) {
      _dataCache[ref] = cached;
      return cached;
    }
    final comma = ref.indexOf(',');
    if (comma < 0) return null;
    try {
      final bytes = base64Decode(ref.substring(comma + 1));
      _dataCache[ref] = bytes;
      while (_dataCache.length > 8) {
        _dataCache.remove(_dataCache.keys.first);
      }
      return bytes;
    } catch (_) {
      return null;
    }
  }

  int? _resolveCacheWidth(BuildContext context) {
    if (cacheWidth != null) return cacheWidth;
    final w = width;
    if (w == null || !w.isFinite || w <= 0) return null;
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    return (w * dpr).round().clamp(32, 1600);
  }

  @override
  Widget build(BuildContext context) {
    final ref = url?.trim() ?? '';
    final fallback = _ArtworkFallback(
      icon: fallbackIcon,
      label: fallbackLabel,
      seed: seed,
    );
    final targetCacheWidth = _resolveCacheWidth(context);
    Widget child;
    if (ref.isEmpty) {
      child = fallback;
    } else if (isDataImageRef(ref)) {
      final bytes = _decodeDataUri(ref);
      if (bytes == null) {
        child = fallback;
      } else {
        final ImageProvider provider = targetCacheWidth == null
            ? MemoryImage(bytes)
            : ResizeImage(
                MemoryImage(bytes),
                width: targetCacheWidth,
                allowUpscaling: false,
              );
        child = Image(
          image: provider,
          width: width,
          height: height,
          fit: fit,
          gaplessPlayback: true,
          filterQuality: filterQuality,
          frameBuilder: fadeIn
              ? (context, image, frame, syncLoaded) {
                  if (syncLoaded) return image;
                  return AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: ShowcardTokens.durFast,
                    curve: ShowcardTokens.curve,
                    child: image,
                  );
                }
              : null,
          errorBuilder: (_, _, _) => fallback,
        );
      }
    } else if (isRemoteImageUrl(ref)) {
      child = Image.network(
        ref,
        width: width,
        height: height,
        fit: fit,
        gaplessPlayback: true,
        cacheWidth: targetCacheWidth,
        filterQuality: filterQuality,
        frameBuilder: fadeIn
            ? (context, image, frame, syncLoaded) {
                if (syncLoaded) return image;
                return AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: ShowcardTokens.durFast,
                  curve: ShowcardTokens.curve,
                  child: image,
                );
              }
            : null,
        loadingBuilder: (context, image, progress) {
          if (progress == null) return image;
          return fallback;
        },
        errorBuilder: (_, _, _) => fallback,
      );
    } else {
      final local = buildLocalFileImage(
        path: localPathFromRef(ref),
        width: width,
        height: height,
        fit: fit,
        filterQuality: filterQuality,
        cacheWidth: targetCacheWidth,
        fallback: fallback,
        fadeIn: fadeIn,
        fadeDuration: ShowcardTokens.durFast,
      );
      child = local ?? fallback;
    }
    if (radius > 0) {
      child = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: child,
      );
    }
    if (width != null || height != null) {
      child = SizedBox(width: width, height: height, child: child);
    }
    return child;
  }
}

class _ArtworkFallback extends StatelessWidget {
  const _ArtworkFallback({required this.icon, this.label, this.seed = 0});
  final IconData icon;
  final String? label;
  final int seed;

  static const _pairs = <List<Color>>[
    [Color(0xFF26262B), Color(0xFF111114)],
    [Color(0xFF2C2823), Color(0xFF141210)],
    [Color(0xFF232B2D), Color(0xFF0F1314)],
    [Color(0xFF2A2C24), Color(0xFF121410)],
    [Color(0xFF2B2528), Color(0xFF141113)],
  ];

  @override
  Widget build(BuildContext context) {
    final pair = _pairs[seed.abs() % _pairs.length];
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: pair,
        ),
      ),
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxW = constraints.maxWidth;
            final maxH = constraints.maxHeight;
            final side = math.min(
              maxW.isFinite ? maxW : double.infinity,
              maxH.isFinite ? maxH : double.infinity,
            );
            final showLabel =
                label != null &&
                label!.isNotEmpty &&
                (!maxH.isFinite || maxH >= 84) &&
                (!maxW.isFinite || maxW >= 96);
            final iconSize = side.isFinite
                ? (side * (showLabel ? 0.3 : 0.5)).clamp(
                    6.0,
                    showLabel ? 28.0 : 22.0,
                  )
                : 28.0;
            return Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: Colors.white.withValues(alpha: 0.55),
                  size: iconSize,
                ),
                if (showLabel) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      label!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.74),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
