import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../core/models/card_design.dart';
import '../../../core/models/media_item.dart';
import '../../../core/models/timed_lyric.dart';
import '../../../shared/widgets/artwork.dart';
import '../domain/template_definition.dart';

class TemplatePreview extends StatefulWidget {
  const TemplatePreview({
    required this.template,
    this.media,
    this.title,
    this.subtitle,
    this.lines,
    this.design = const CardDesign(),
    this.radius = 16,
    this.aspectRatioOverride,
    this.animate = true,
    this.exportQuality = false,
    this.vinylTurns,
    this.audioBands = const [],
    this.audioLive = false,
    this.audioUnavailable = false,
    this.audioPlaying = false,
    this.audioPosition = Duration.zero,
    this.audioProgress = 0,
    this.timedLyrics = const [],
    this.liveTimedLyrics = const [],
    super.key,
  });

  final TemplateDefinition template;
  final MediaItem? media;
  final String? title;
  final String? subtitle;

  final List<String>? lines;

  final CardDesign design;
  final double radius;

  final double? aspectRatioOverride;

  final bool animate;
  final bool exportQuality;

  final double? vinylTurns;

  final List<double> audioBands;

  final bool audioLive;

  final bool audioUnavailable;

  final bool audioPlaying;

  final Duration audioPosition;

  final double audioProgress;

  final List<TimedLyricLine> timedLyrics;
  final List<TimedLyricLine> liveTimedLyrics;

  @override
  State<TemplatePreview> createState() => _TemplatePreviewState();
}

class _TemplatePreviewState extends State<TemplatePreview>
    with SingleTickerProviderStateMixin {
  AnimationController? _spin;

  bool get _shouldSpin {
    if (!widget.animate || widget.vinylTurns != null) return false;
    return switch (widget.template.layout) {
      TemplateLayout.vinylExperience => widget.design.vinylSpin,
      TemplateLayout.cdJewelCase => widget.design.cdSpin,
      _ => false,
    };
  }

  @override
  void initState() {
    super.initState();
    _syncSpin();
  }

  @override
  void didUpdateWidget(covariant TemplatePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSpin();
  }

  void _syncSpin() {
    if (_shouldSpin) {
      _spin ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1800),
      );
      if (!_spin!.isAnimating) _spin!.repeat();
    } else {
      _spin?.stop();
    }
  }

  @override
  void dispose() {
    _spin?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String pick(String? override, String? fallback, String templateValue) {
      if (override != null && override.trim().isNotEmpty) {
        return override.trim();
      }
      if (fallback != null && fallback.trim().isNotEmpty) {
        return fallback.trim();
      }
      return templateValue;
    }

    final design = widget.design;
    final template = widget.template;
    final media = widget.media;
    final heading = pick(
      design.title,
      widget.title,
      media?.title ?? template.name,
    );
    final sub = pick(
      design.subtitle,
      widget.subtitle,
      media?.subtitle ?? template.description,
    );
    final customLyrics = design.lyrics?.trim() ?? '';
    final customOverview = design.overview?.trim() ?? '';
    final customLines = widget.lines;
    final lineList = customLyrics.isNotEmpty
        ? customLyrics
              .split('\n')
              .map((line) => line.trim())
              .where((line) => line.isNotEmpty)
              .toList()
        : (customLines != null && customLines.isNotEmpty)
        ? customLines
        : [
            if (sub.isNotEmpty) sub,
            if (customOverview.isNotEmpty)
              customOverview
            else if (media?.overview.isNotEmpty ?? false)
              media!.overview,
          ];
    final spin = _shouldSpin ? _spin : null;
    return AspectRatio(
      aspectRatio:
          widget.aspectRatioOverride ??
          design.aspectRatio ??
          template.aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final scene = _TemplateScene(
            template: template,
            media: media,
            design: design,
            title: heading,
            subtitle: sub,
            lines: lineList,
            w: w,
            h: h,
            s: w / 300,
            spin: spin,
            vinylTurns: widget.vinylTurns,
            audioBands: widget.audioBands,
            audioLive: widget.audioLive,
            audioUnavailable: widget.audioUnavailable,
            audioPlaying: widget.audioPlaying,
            audioPosition: widget.audioPosition,
            audioProgress: widget.audioProgress,
            timedLyrics: widget.timedLyrics,
            liveTimedLyrics: widget.liveTimedLyrics,
            exportQuality: widget.exportQuality,
          );
          return ClipRRect(
            borderRadius: BorderRadius.circular(
              design.cornerRadius ?? widget.radius,
            ),
            child: RepaintBoundary(child: scene.build(context)),
          );
        },
      ),
    );
  }
}

class _TemplateScene {
  _TemplateScene({
    required this.template,
    required this.media,
    required this.design,
    required this.title,
    required this.subtitle,
    required this.lines,
    required this.w,
    required this.h,
    required this.s,
    this.spin,
    this.vinylTurns,
    this.audioBands = const [],
    this.audioLive = false,
    this.audioUnavailable = false,
    this.audioPlaying = false,
    this.audioPosition = Duration.zero,
    this.audioProgress = 0,
    this.timedLyrics = const [],
    this.liveTimedLyrics = const [],
    this.exportQuality = false,
  });

  final TemplateDefinition template;
  final MediaItem? media;
  final CardDesign design;
  final String title;
  final String subtitle;
  final List<String> lines;
  final double w;
  final double h;

  final double s;

  final Animation<double>? spin;

  final double? vinylTurns;

  final List<double> audioBands;
  final bool audioLive;
  final bool audioUnavailable;
  final bool audioPlaying;
  final Duration audioPosition;
  final double audioProgress;
  final List<TimedLyricLine> timedLyrics;
  final List<TimedLyricLine> liveTimedLyrics;
  final bool exportQuality;

  Color get primary => design.primaryColor != null
      ? Color(design.primaryColor!)
      : Color(template.primaryColor);
  Color get secondary => design.secondaryColor != null
      ? Color(design.secondaryColor!)
      : Color(template.secondaryColor);
  Color get background => design.backgroundColor != null
      ? Color(design.backgroundColor!)
      : Color(template.backgroundColor);

  Color get rootBackground =>
      template.layout == TemplateLayout.classicCard ||
          design.backgroundType == CardBackgroundType.template
      ? background
      : Colors.transparent;

  Color get scrimColor => rootBackground == Colors.transparent
      ? const Color(0xFF000000)
      : background;

  String get categoryText =>
      (media?.displayType ?? template.family.label).toUpperCase();

  String get genreText => (media?.genres ?? template.tags.join(' · ')).trim();

  String get overviewText {
    final custom = design.overview?.trim() ?? '';
    if (custom.isNotEmpty) return custom;
    return media?.overview.trim() ?? '';
  }

  bool get showOverview => design.showDescription && overviewText.isNotEmpty;

  TextAlign get textAlign => switch (design.textAlign) {
    CardTextAlign.left => TextAlign.left,
    CardTextAlign.center => TextAlign.center,
    CardTextAlign.right => TextAlign.right,
  };

  CrossAxisAlignment get textCross => switch (design.textAlign) {
    CardTextAlign.left => CrossAxisAlignment.start,
    CardTextAlign.center => CrossAxisAlignment.center,
    CardTextAlign.right => CrossAxisAlignment.end,
  };

  MainAxisAlignment get textMain => switch (design.textAlign) {
    CardTextAlign.left => MainAxisAlignment.start,
    CardTextAlign.center => MainAxisAlignment.center,
    CardTextAlign.right => MainAxisAlignment.end,
  };

  Alignment get textAlignAlignment => switch (design.textAlign) {
    CardTextAlign.left => Alignment.centerLeft,
    CardTextAlign.center => Alignment.center,
    CardTextAlign.right => Alignment.centerRight,
  };

  Alignment get textPositionAlignment => switch (design.textPosition) {
    CardTextPosition.top => switch (design.textAlign) {
      CardTextAlign.left => Alignment.topLeft,
      CardTextAlign.center => Alignment.topCenter,
      CardTextAlign.right => Alignment.topRight,
    },
    CardTextPosition.middle => switch (design.textAlign) {
      CardTextAlign.left => Alignment.centerLeft,
      CardTextAlign.center => Alignment.center,
      CardTextAlign.right => Alignment.centerRight,
    },
    CardTextPosition.bottom => switch (design.textAlign) {
      CardTextAlign.left => Alignment.bottomLeft,
      CardTextAlign.center => Alignment.bottomCenter,
      CardTextAlign.right => Alignment.bottomRight,
    },
  };

  String? get artUrl {
    final override = design.artworkUrl?.trim() ?? '';
    if (override.isNotEmpty) return override;
    return media?.artworkUrl;
  }

  IconData get artIcon => switch (media?.kind) {
    MediaKind.movie || MediaKind.tvShow => Icons.movie_creation_outlined,
    MediaKind.music => Icons.album_outlined,
    MediaKind.game => Icons.sports_esports_outlined,
    _ => Icons.image_outlined,
  };

  Widget art({
    double? width,
    double? height,
    double radius = 0,
    BoxFit fit = BoxFit.cover,
    int? cacheWidth,
  }) {
    final image = Artwork(
      url: artUrl,
      width: width,
      height: height,
      fit: fit,
      radius: radius,
      fallbackIcon: artIcon,
      fallbackLabel: media == null ? null : title,
      cacheWidth: exportQuality ? 1080 : cacheWidth,
      filterQuality: exportQuality ? FilterQuality.high : FilterQuality.low,
      fadeIn: !exportQuality && (width ?? w) >= 120,
    );
    final isClassic = template.layout == TemplateLayout.classicCard;
    final scale =
        design.artworkZoom *
        (isClassic ? 1.0 : design.posterScale) *
        (isClassic ? 1.0 : design.frameHeight / 350.0);
    final dx = isClassic ? 0.0 : design.posterX * s * 0.5;
    final dy = isClassic ? 0.0 : design.posterY * s * 0.5;
    if (scale == 1.0 && dx == 0 && dy == 0) return image;
    return ClipRect(
      child: Transform.translate(
        offset: Offset(dx, dy),
        child: Transform.scale(scale: scale, child: image),
      ),
    );
  }

  Widget description({
    double size = 9,
    Color? color,
    int maxLines = 2,
    double spacing = 0,
    FontWeight weight = FontWeight.w500,
    double height = 1.3,
  }) {
    if (!showOverview) return const SizedBox.shrink();
    return txt(
      overviewText,
      role: _TextRole.description,
      size: size,
      color: color ?? Colors.white.withValues(alpha: 0.62),
      maxLines: maxLines,
      weight: weight,
      spacing: spacing,
      height: height,
    );
  }

  Widget metaBlock({
    Color? categoryColor,
    Color? genreColor,
    Color? descColor,
    Color? lineColor,
    double scale = 1.0,
    int maxDescLines = 2,
    bool showCategory = true,
    double gap = 3,
  }) {
    final hasCategory = showCategory && categoryText.isNotEmpty;
    final hasGenres = genreText.isNotEmpty;
    if (!hasCategory && !hasGenres && !showOverview) {
      return const SizedBox.shrink();
    }
    final catColor = categoryColor ?? Colors.white.withValues(alpha: 0.58);
    final lineCol = lineColor ?? catColor.withValues(alpha: 0.35);
    final categoryLabel = txt(
      categoryText,
      role: _TextRole.category,
      size: 7.2 * scale,
      weight: FontWeight.w800,
      color: catColor,
      spacing: 1.3,
      maxLines: 1,
      applyAlign: false,
    );
    final Widget categoryRow;
    if (!design.showCategoryLine) {
      categoryRow = Align(alignment: textAlignAlignment, child: categoryLabel);
    } else {
      categoryRow = Align(
        alignment: textAlignAlignment,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (design.textAlign != CardTextAlign.right)
              Flexible(
                child: Container(
                  height: 1,
                  constraints: BoxConstraints(
                    maxWidth: 56 * s * scale,
                    minWidth: 10 * s,
                  ),
                  margin: EdgeInsets.only(right: 7 * s * scale),
                  color: lineCol,
                ),
              ),
            categoryLabel,
            if (design.textAlign != CardTextAlign.left)
              Flexible(
                child: Container(
                  height: 1,
                  constraints: BoxConstraints(
                    maxWidth: 56 * s * scale,
                    minWidth: 10 * s,
                  ),
                  margin: EdgeInsets.only(left: 7 * s * scale),
                  color: lineCol,
                ),
              ),
          ],
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: textCross,
      children: [
        if (hasCategory) categoryRow,
        if (hasGenres)
          Padding(
            padding: EdgeInsets.only(top: hasCategory ? gap * s : 0),
            child: txt(
              genreText,
              role: _TextRole.genres,
              size: 7.0 * scale,
              weight: FontWeight.w600,
              color: genreColor ?? Colors.white.withValues(alpha: 0.42),
              spacing: 0.35,
              maxLines: 1,
              height: 1.2,
            ),
          ),
        if (showOverview)
          Padding(
            padding: EdgeInsets.only(
              top: (hasCategory || hasGenres) ? gap * s : 0,
            ),
            child: description(
              size: 7.8 * scale,
              color: descColor,
              maxLines: maxDescLines,
              height: 1.3,
            ),
          ),
      ],
    );
  }

  Widget txt(
    String value, {
    double size = 16,
    Color? color,
    FontWeight weight = FontWeight.w700,
    double spacing = -0.2,
    double height = 1.05,
    int maxLines = 2,
    FontStyle? style,
    String? family,
    List<Shadow>? shadows,
    _TextRole role = _TextRole.auto,
    bool applyAlign = true,
  }) {
    final heading = title.toUpperCase();
    final subUpper = subtitle.toUpperCase();
    final autoHeading =
        value == title || value == heading || value == title.toLowerCase();
    final autoSubtitle =
        subtitle.isNotEmpty &&
        (value == subtitle ||
            value == subUpper ||
            value == subtitle.toLowerCase());
    final isHeading =
        role == _TextRole.title || (role == _TextRole.auto && autoHeading);
    final isSubtitle =
        role == _TextRole.subtitle || (role == _TextRole.auto && autoSubtitle);
    final factor = switch (role) {
      _TextRole.title => design.titleSize / 32.0,
      _TextRole.subtitle => design.subtitleSize / 14.0,
      _TextRole.category => design.categorySize / 10.0,
      _TextRole.genres => design.genresSize / 10.0,
      _TextRole.description => design.descSize / 12.0,
      _TextRole.label => design.categorySize / 10.0,
      _TextRole.auto =>
        isHeading
            ? design.titleSize / 32.0
            : isSubtitle
            ? design.subtitleSize / 14.0
            : design.categorySize / 10.0,
    };
    final text = switch (design.textCase) {
      CardTextCase.none => value,
      CardTextCase.upper => value.toUpperCase(),
      CardTextCase.lower => value.toLowerCase(),
    };
    final override = design.textColor != null ? Color(design.textColor!) : null;
    final Color effectiveColor;
    if (override != null) {
      effectiveColor = override.withValues(alpha: color?.a ?? 1.0);
    } else {
      effectiveColor = color ?? Colors.white;
    }
    final mappedFamily = switch (design.font) {
      CardFontChoice.template => null,
      CardFontChoice.sans => 'sans-serif',
      CardFontChoice.serif => 'serif',
      CardFontChoice.mono => 'monospace',
    };
    final effectiveFamily = mappedFamily == null
        ? family
        : (isHeading || design.applyFontToAll ? mappedFamily : family);
    final useGradient = isHeading && design.useGradientText;
    final child = Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      style: TextStyle(
        color: useGradient ? Colors.white : effectiveColor,
        fontSize: size * s * design.textScale * factor,
        fontWeight: weight,
        letterSpacing: spacing * s + design.letterSpacing * s,
        height: height,
        fontStyle: style ?? FontStyle.normal,
        fontFamily: effectiveFamily,
        shadows: shadows,
        fontFamilyFallback: design.font == CardFontChoice.template
            ? null
            : const ['Roboto', 'Arial', 'Noto Sans'],
      ),
    );
    final Widget styled = useGradient
        ? ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [Color(design.gradientStart), Color(design.gradientEnd)],
            ).createShader(bounds),
            blendMode: BlendMode.srcIn,
            child: child,
          )
        : child;
    if (!applyAlign) return styled;
    return Align(alignment: textAlignAlignment, child: styled);
  }

  Widget bar(
    double widthFactor, {
    Color? color,
    double heightFactor = 4,
    double radiusFactor = 2,
  }) => Container(
    width: w * widthFactor,
    height: heightFactor * s,
    decoration: BoxDecoration(
      color: color ?? Colors.white.withValues(alpha: 0.22),
      borderRadius: BorderRadius.circular(radiusFactor * s),
    ),
  );

  double _backdropSigma(double radius) =>
      math.max(0.0, radius) * (w / 380).clamp(0.15, 4.0);

  Widget _blurFilter({required double radius, required Widget child}) {
    final sigma = _backdropSigma(radius);
    if (sigma <= 0) return child;
    return ImageFiltered(
      imageFilter: ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: TileMode.decal,
      ),
      child: child,
    );
  }

  Widget _universalBackdrop() {
    final base = ColoredBox(color: background);
    switch (design.backgroundType) {
      case CardBackgroundType.template:
        return base;
      case CardBackgroundType.blur:
        return Stack(
          fit: StackFit.expand,
          children: [
            base,
            if (artUrl != null && artUrl!.isNotEmpty)
              Opacity(
                opacity: design.backgroundOpacity,
                child: ClipRect(
                  child: _blurFilter(
                    radius: design.backgroundBlur,
                    child: Transform.scale(
                      scale: design.backgroundZoom,
                      child: Artwork(
                        url: artUrl,
                        width: w,
                        height: h,
                        fit: BoxFit.cover,
                        fallbackIcon: artIcon,
                        fallbackLabel: media == null ? null : title,
                        filterQuality: FilterQuality.medium,
                        fadeIn: false,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      case CardBackgroundType.solid:
        return Stack(
          fit: StackFit.expand,
          children: [
            base,
            Opacity(
              opacity: design.backgroundOpacity,
              child: ColoredBox(color: Color(design.solidColor)),
            ),
          ],
        );
      case CardBackgroundType.gradient:
        return Stack(
          fit: StackFit.expand,
          children: [
            base,
            Opacity(
              opacity: design.backgroundOpacity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(design.bgGradientStart),
                      Color(design.bgGradientEnd),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
    }
  }

  Widget overlayText(Widget child, {EdgeInsetsGeometry? padding}) {
    final pad = padding ?? EdgeInsets.all(w * 0.08);
    return Positioned.fill(
      child: Padding(
        padding: pad,
        child: LayoutBuilder(
          builder: (context, box) => Align(
            alignment: textPositionAlignment,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: textPositionAlignment,
              child: SizedBox(width: box.maxWidth, child: child),
            ),
          ),
        ),
      ),
    );
  }

  Widget textPositionScrim({double alpha = 0.82}) {
    final c = scrimColor;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: switch (design.textPosition) {
              CardTextPosition.top => [
                c.withValues(alpha: alpha),
                c.withValues(alpha: alpha * 0.55),
                Colors.transparent,
              ],
              CardTextPosition.middle => [
                Colors.transparent,
                c.withValues(alpha: alpha),
                Colors.transparent,
              ],
              CardTextPosition.bottom => [
                Colors.transparent,
                c.withValues(alpha: alpha * 0.55),
                c.withValues(alpha: alpha),
              ],
            },
            stops: switch (design.textPosition) {
              CardTextPosition.top => const [0.0, 0.34, 0.74],
              CardTextPosition.middle => const [0.18, 0.5, 0.82],
              CardTextPosition.bottom => const [0.26, 0.66, 1.0],
            },
          ),
        ),
      ),
    );
  }

  Widget build(BuildContext context) {
    final content = switch (template.layout) {
      TemplateLayout.vinylExperience => _vinyl(),
      TemplateLayout.cdJewelCase => _cd(),
      TemplateLayout.cassette => _cassette(),
      TemplateLayout.musicPlayer => _player(),
      TemplateLayout.lyricsCard => _lyrics(),
      TemplateLayout.audioVisualizer => _visualizer(),
      TemplateLayout.recordCollector => _recordCollector(),
      TemplateLayout.cinematicPoster => _poster(),
      TemplateLayout.filmRoll => _filmRoll(),
      TemplateLayout.movieTicket => _ticket(),
      TemplateLayout.editorialReview => _editorialReview(),
      TemplateLayout.minimalFilmCard => _minimalFilm(),
      TemplateLayout.classicCard => _classicCard(),
      TemplateLayout.gameCollectible => _gameCollectible(),
      TemplateLayout.holoTradingCard => _holoCard(),
      TemplateLayout.gameCover => _gameCover(),
      TemplateLayout.achievementCard => _achievement(),
      TemplateLayout.moodboard => _moodboard(),
      TemplateLayout.scrapbook => _scrapbook(),
      TemplateLayout.editorialMagazine => _magazine(),
      TemplateLayout.minimal => _minimal(),
      TemplateLayout.quoteCard => _quote(),
      TemplateLayout.vintage => _vintage(),
      TemplateLayout.retro => _retro(),
      TemplateLayout.cinematic => _cinematic(),
    };
    if (template.layout == TemplateLayout.classicCard ||
        design.backgroundType == CardBackgroundType.template) {
      return content;
    }
    return Stack(
      fit: StackFit.expand,
      children: [_universalBackdrop(), content],
    );
  }

  Widget _vinyl() {
    final side = math.min(w, h);
    final ls = side / 300;
    final k = side / w;
    final cover = side * 0.62;
    final disc = side * 0.56;
    final compositeWidth = cover * 0.96 + disc / 2;
    final left = (w - compositeWidth) / 2;
    final coverTop = (h - cover) / 2;
    final discLeft = left + cover * 0.96 - disc / 2;
    final discTop = (h - disc) / 2;
    final pivot = Offset(
      left + compositeWidth - side * 0.055,
      (h - side) / 2 + side * 0.075,
    );
    final armLength = side * 0.34;
    const armAngle = 1.86;

    final discWidget = _VinylDisc(
      size: disc,
      s: ls,
      primary: primary,
      secondary: secondary,
      recordColor: design.vinylRecordColor != null
          ? Color(design.vinylRecordColor!)
          : null,
      labelColor: design.vinylLabelColor != null
          ? Color(design.vinylLabelColor!)
          : null,
      labelImageUrl: design.vinylLabelImageUrl,
    );
    final spinning = spin != null
        ? RotationTransition(
            turns: spin!,
            child: RepaintBoundary(child: discWidget),
          )
        : Transform.rotate(
            angle: (vinylTurns ?? 0) * 2 * math.pi,
            child: RepaintBoundary(child: discWidget),
          );

    return Container(
      color: rootBackground,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.35, 0.05),
                  radius: 1.1,
                  colors: [primary.withValues(alpha: 0.2), rootBackground],
                ),
              ),
            ),
          ),
          Positioned(
            left: left + cover * 0.06,
            top: coverTop + cover - side * 0.035,
            child: Container(
              width: cover * 0.92,
              height: side * 0.09,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.all(
                  Radius.elliptical(cover * 0.46, side * 0.045),
                ),
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.5),
                    Colors.black.withValues(alpha: 0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          Positioned(left: discLeft, top: discTop, child: spinning),
          Positioned(
            left: left,
            top: coverTop,
            child: Container(
              width: cover,
              height: cover,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8 * ls),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.55),
                    blurRadius: 20 * ls,
                    offset: Offset(7 * ls, 12 * ls),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8 * ls),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    art(width: cover, height: cover, fit: BoxFit.cover),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: switch (design.textPosition) {
                            CardTextPosition.top => [
                              Colors.black.withValues(alpha: 0.84),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.05),
                            ],
                            CardTextPosition.middle => [
                              Colors.black.withValues(alpha: 0.05),
                              Colors.black.withValues(alpha: 0.78),
                              Colors.black.withValues(alpha: 0.05),
                            ],
                            CardTextPosition.bottom => [
                              Colors.black.withValues(alpha: 0.05),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.84),
                            ],
                          },
                          stops: switch (design.textPosition) {
                            CardTextPosition.top => const [0.0, 0.58, 1.0],
                            CardTextPosition.middle => const [0.0, 0.5, 1.0],
                            CardTextPosition.bottom => const [0.0, 0.42, 1.0],
                          },
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.16),
                            Colors.white.withValues(alpha: 0.0),
                            Colors.white.withValues(alpha: 0.05),
                          ],
                          stops: const [0.0, 0.38, 0.62],
                        ),
                      ),
                    ),
                    Positioned(
                      left: cover * 0.04,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 1.2 * ls,
                        color: Colors.black.withValues(alpha: 0.3),
                      ),
                    ),
                    Positioned(
                      left: cover * 0.05,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 1 * ls,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    Positioned(
                      left: 13 * ls,
                      top: 11 * ls,
                      right: 11 * ls,
                      child: Row(
                        children: [
                          Expanded(
                            child: txt(
                              'SHOWCARD PRESSING',
                              size: 5.6 * k,
                              spacing: 1.5,
                              color: Colors.white.withValues(alpha: 0.78),
                              maxLines: 1,
                            ),
                          ),
                          SizedBox(width: 4 * ls),
                          txt(
                            '33⅓ RPM',
                            size: 5.6 * k,
                            spacing: 1.2,
                            color: Colors.white.withValues(alpha: 0.6),
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                    Positioned.fill(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          13 * ls,
                          25 * ls,
                          11 * ls,
                          12 * ls,
                        ),
                        child: LayoutBuilder(
                          builder: (context, box) => Align(
                            alignment: textPositionAlignment,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: textPositionAlignment,
                              child: SizedBox(
                                width: box.maxWidth,
                                child: Column(
                                  crossAxisAlignment: textCross,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Align(
                                      alignment: textAlignAlignment,
                                      child: Container(
                                        width: 20 * ls,
                                        height: 1.6 * ls,
                                        color: primary,
                                      ),
                                    ),
                                    SizedBox(height: 5 * ls),
                                    txt(
                                      title,
                                      role: _TextRole.title,
                                      size: 13 * k,
                                      maxLines: 2,
                                      height: 1.0,
                                      spacing: -0.3,
                                    ),
                                    SizedBox(height: 4 * ls),
                                    txt(
                                      subtitle,
                                      role: _TextRole.subtitle,
                                      size: 7.5 * k,
                                      weight: FontWeight.w600,
                                      color: primary,
                                      maxLines: 1,
                                      spacing: 0.6,
                                    ),
                                    SizedBox(height: 4 * ls),
                                    metaBlock(
                                      scale: 0.92,
                                      categoryColor: Colors.white.withValues(
                                        alpha: 0.76,
                                      ),
                                      genreColor: Colors.white.withValues(
                                        alpha: 0.58,
                                      ),
                                      descColor: Colors.white.withValues(
                                        alpha: 0.74,
                                      ),
                                      lineColor: Colors.white.withValues(
                                        alpha: 0.38,
                                      ),
                                      gap: 2,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (design.vinylTonearm) ...[
            Positioned(
              left: pivot.dx,
              top: pivot.dy,
              child: Transform.translate(
                offset: Offset(2 * ls, 4 * ls),
                child: Transform.rotate(
                  angle: armAngle,
                  alignment: Alignment.topLeft,
                  child: Container(
                    width: armLength,
                    height: 3.2 * ls,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2 * ls),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: pivot.dx,
              top: pivot.dy,
              child: Transform.rotate(
                angle: armAngle,
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: armLength,
                  height: 3.4 * ls,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2 * ls),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(alpha: 0.82),
                              Colors.white.withValues(alpha: 0.42),
                              Colors.white.withValues(alpha: 0.16),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        child: Container(
                          width: 13 * ls,
                          height: 7.5 * ls,
                          decoration: BoxDecoration(
                            color: const Color(0xFF18181C),
                            borderRadius: BorderRadius.circular(2 * ls),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                              width: 0.6 * ls,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: pivot.dx - 12 * ls,
              top: pivot.dy - 12 * ls,
              child: Container(
                width: 24 * ls,
                height: 24 * ls,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [Color(0xFF4A4A52), Color(0xFF1A1A1F)],
                    stops: [0.2, 1.0],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 0.8 * ls,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 6 * ls,
                      offset: Offset(0, 2 * ls),
                    ),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: 9 * ls,
                    height: 9 * ls,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [primary, secondary]),
                      border: Border.all(
                        color: Colors.black.withValues(alpha: 0.4),
                        width: 0.8 * ls,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _cd() {
    final side = math.min(w, h);
    final ls = side / 300;
    final k = side / w;
    final showDisc = design.cdShowDisc;
    final showSpine = design.cdShowSpine;
    final caseW = showDisc ? side * 0.6 : side * 0.82;
    final caseH = caseW * 0.88;
    final disc = showDisc ? side * 0.46 : 0.0;
    final spine = showSpine ? side * 0.072 : 0.0;
    final textPad = EdgeInsets.fromLTRB(
      w * 0.085,
      h * 0.055,
      w * 0.085,
      h * 0.05,
    );
    final discSpinning = spin != null
        ? RotationTransition(
            turns: spin!,
            child: RepaintBoundary(
              child: _CompactDisc(
                size: disc,
                ls: ls,
                primary: primary,
                secondary: secondary,
                holeColor: scrimColor,
                imageUrl: design.cdDiscImageUrl,
              ),
            ),
          )
        : Transform.rotate(
            angle: (vinylTurns ?? 0) * 2 * math.pi,
            child: RepaintBoundary(
              child: _CompactDisc(
                size: disc,
                ls: ls,
                primary: primary,
                secondary: secondary,
                holeColor: scrimColor,
                imageUrl: design.cdDiscImageUrl,
              ),
            ),
          );

    final jewelCase = Container(
      width: caseW,
      height: caseH,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7 * ls),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x33FFFFFF), Color(0x0DFFFFFF)],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.28),
          width: 1.4 * ls,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 18 * ls,
            offset: Offset(0, 10 * ls),
          ),
        ],
      ),
      padding: EdgeInsets.all(4 * ls),
      child: Row(
        children: [
          if (showSpine)
            Container(
              width: spine,
              margin: EdgeInsets.only(right: 4 * ls),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(3 * ls),
              ),
              child: Center(
                child: RotatedBox(
                  quarterTurns: 3,
                  child: SizedBox(
                    width: math.max(0, caseH - 24 * ls),
                    child: txt(
                      title,
                      size: 7.5 * k,
                      spacing: 1.4,
                      maxLines: 1,
                      color: primary,
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3 * ls),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  art(width: caseW, height: caseH, fit: BoxFit.cover),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.2),
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(alpha: 0.07),
                        ],
                        stops: const [0.0, 0.4, 0.62],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(
          'COMPACT DISC',
          role: _TextRole.label,
          size: 5.4 * k,
          weight: FontWeight.w700,
          color: Colors.white.withValues(alpha: 0.45),
          maxLines: 1,
          spacing: 1.4,
        ),
        SizedBox(height: 3 * ls),
        txt(
          title,
          role: _TextRole.title,
          size: 15 * k,
          maxLines: 2,
          height: 1.0,
          spacing: -0.4,
        ),
        SizedBox(height: 4 * ls),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 8 * k,
          weight: FontWeight.w600,
          color: primary,
          maxLines: 2,
          spacing: 0.8,
        ),
        SizedBox(height: 5 * ls),
        metaBlock(
          categoryColor: Colors.white.withValues(alpha: 0.55),
          genreColor: Colors.white.withValues(alpha: 0.42),
          descColor: Colors.white.withValues(alpha: 0.64),
          gap: 2.5,
        ),
      ],
    );

    Widget artStage() => LayoutBuilder(
      builder: (context, box) {
        final compositeWidth = showDisc ? caseW * 0.98 + disc / 2 : caseW;
        final left = (box.maxWidth - compositeWidth) / 2;
        final caseTop = math.max(0.0, (box.maxHeight - caseH) / 2);
        final discLeft = left + caseW * 0.98 - disc / 2;
        final discTop = math.max(0.0, (box.maxHeight - disc) / 2);
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            if (showDisc)
              Positioned(left: discLeft, top: discTop, child: discSpinning),
            Positioned(left: left, top: caseTop, child: jewelCase),
          ],
        );
      },
    );

    Widget scaledText(double maxWidth) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: textPositionAlignment,
      child: SizedBox(width: maxWidth, child: textBlock),
    );

    final Widget body;
    if (design.textPosition == CardTextPosition.middle) {
      body = Stack(
        fit: StackFit.expand,
        children: [
          Padding(padding: textPad, child: artStage()),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      scrimColor.withValues(alpha: 0.78),
                      Colors.transparent,
                    ],
                    stops: const [0.22, 0.5, 0.78],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: textPad,
            child: LayoutBuilder(
              builder: (context, box) => Align(
                alignment: Alignment.center,
                child: scaledText(box.maxWidth),
              ),
            ),
          ),
        ],
      );
    } else {
      final top = design.textPosition == CardTextPosition.top;
      body = Padding(
        padding: textPad,
        child: LayoutBuilder(
          builder: (context, box) => Column(
            crossAxisAlignment: textCross,
            children: [
              if (top) ...[
                Flexible(
                  flex: showOverview ? 2 : 1,
                  child: scaledText(box.maxWidth),
                ),
                SizedBox(height: h * 0.02),
              ],
              Expanded(flex: 3, child: artStage()),
              if (!top) ...[
                SizedBox(height: h * 0.02),
                Flexible(
                  flex: showOverview ? 2 : 1,
                  child: scaledText(box.maxWidth),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Container(
      color: rootBackground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.45, -0.05),
                radius: 1.05,
                colors: [primary.withValues(alpha: 0.18), rootBackground],
              ),
            ),
          ),
          body,
        ],
      ),
    );
  }

  Widget _cassette() {
    return Container(
      color: rootBackground,
      child: LayoutBuilder(
        builder: (context, box) {
          final bodyW = math.min(box.maxWidth * 0.94, box.maxHeight * 1.46);
          final bodyH = bodyW / 1.55;
          final u = bodyW / 300;
          final labelH = bodyH * 0.46;
          final windowH = bodyH * 0.27;
          final artSide = labelH - 12 * u;
          final tapeColor = Color.lerp(
            secondary,
            const Color(0xFF1A0F0A),
            0.55,
          )!;
          final labelGradient = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(primary, Colors.white, 0.18)!,
              primary,
              Color.lerp(primary, Colors.black, 0.12)!,
            ],
            stops: const [0.0, 0.55, 1.0],
          );
          Widget screw({required double left, double? top, double? bottom}) =>
              Positioned(
                left: left * u,
                top: top == null ? null : top * u,
                bottom: bottom == null ? null : bottom * u,
                child: Container(
                  width: 5.5 * u,
                  height: 5.5 * u,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF14110F),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                      width: 0.8 * u,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 2.4 * u,
                      height: 0.8 * u,
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                  ),
                ),
              );

          return Center(
            child: SizedBox(
              width: bodyW,
              height: bodyH,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15 * u),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF3B3430),
                            Color(0xFF1F1A18),
                            Color(0xFF0E0C0B),
                          ],
                          stops: [0.0, 0.55, 1.0],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                          width: 1.2 * u,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.55),
                            blurRadius: 18 * u,
                            offset: Offset(0, 8 * u),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned.fill(
                    left: 6 * u,
                    right: 6 * u,
                    top: 6 * u,
                    bottom: 6 * u,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11 * u),
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.4),
                          width: 1 * u,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 26 * u,
                    right: 26 * u,
                    top: 3.5 * u,
                    height: 1.6 * u,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(2 * u),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 18 * u,
                    right: 18 * u,
                    top: 16 * u,
                    height: labelH,
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4 * u),
                        gradient: labelGradient,
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.18),
                          width: 0.8 * u,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 4 * u,
                            offset: Offset(0, 2 * u),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Padding(
                            padding: EdgeInsets.all(6 * u),
                            child: Container(
                              width: artSide,
                              height: artSide,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2 * u),
                                border: Border.all(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  width: 0.8 * u,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: art(
                                width: artSide,
                                height: artSide,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                3 * u,
                                6 * u,
                                9 * u,
                                6 * u,
                              ),
                              child: LayoutBuilder(
                                builder: (context, tb) => Align(
                                  alignment: textPositionAlignment,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: textPositionAlignment,
                                    child: SizedBox(
                                      width: tb.maxWidth,
                                      child: Column(
                                        crossAxisAlignment: textCross,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          txt(
                                            'SIDE A',
                                            role: _TextRole.label,
                                            size: 5.6,
                                            spacing: 1.2,
                                            color: Colors.black.withValues(
                                              alpha: 0.55,
                                            ),
                                            maxLines: 1,
                                          ),
                                          SizedBox(height: 1.5 * u),
                                          txt(
                                            title,
                                            role: _TextRole.title,
                                            size: 11,
                                            color: Colors.black,
                                            maxLines: 1,
                                          ),
                                          SizedBox(height: 1.5 * u),
                                          txt(
                                            subtitle,
                                            role: _TextRole.subtitle,
                                            size: 8,
                                            color: Colors.black.withValues(
                                              alpha: 0.65,
                                            ),
                                            weight: FontWeight.w500,
                                            maxLines: 1,
                                          ),
                                          SizedBox(height: 2.5 * u),
                                          metaBlock(
                                            scale: 0.82,
                                            categoryColor: Colors.black
                                                .withValues(alpha: 0.72),
                                            genreColor: Colors.black.withValues(
                                              alpha: 0.58,
                                            ),
                                            descColor: Colors.black.withValues(
                                              alpha: 0.72,
                                            ),
                                            lineColor: Colors.black.withValues(
                                              alpha: 0.35,
                                            ),
                                            maxDescLines: 2,
                                            gap: 1.4,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: bodyW * 0.2,
                    right: bodyW * 0.2,
                    top: bodyH * 0.56,
                    height: windowH,
                    child: Container(
                      padding: EdgeInsets.all(5 * u),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0909),
                        borderRadius: BorderRadius.circular(windowH * 0.32),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                          width: 1.2 * u,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.55),
                            blurRadius: 4 * u,
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            left: 18 * u,
                            right: 18 * u,
                            bottom: 3 * u,
                            height: 3 * u,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: tapeColor,
                                borderRadius: BorderRadius.circular(2 * u),
                              ),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (var i = 0; i < 2; i++)
                                SizedBox(
                                  width: windowH - 10 * u,
                                  height: windowH - 10 * u,
                                  child: CustomPaint(
                                    painter: _CassetteReelPainter(
                                      tapeColor: tapeColor,
                                      hubColor: Color.lerp(
                                        primary,
                                        Colors.white,
                                        0.25,
                                      )!,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: bodyW * 0.17,
                    right: bodyW * 0.17,
                    top: bodyH * 0.85,
                    height: bodyH * 0.095,
                    child: CustomPaint(
                      painter: _CassetteHeadPainter(
                        color: const Color(0xFF070606),
                        highlight: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  screw(left: 8, top: 8),
                  screw(left: 8, bottom: 8),
                  Positioned(
                    right: 8 * u,
                    top: 8 * u,
                    child: Container(
                      width: 5.5 * u,
                      height: 5.5 * u,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF14110F),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                          width: 0.8 * u,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 2.4 * u,
                          height: 0.8 * u,
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8 * u,
                    bottom: 8 * u,
                    child: Container(
                      width: 5.5 * u,
                      height: 5.5 * u,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF14110F),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                          width: 0.8 * u,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 2.4 * u,
                          height: 0.8 * u,
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _player() {
    final compact = h < w;
    final gap = h * (compact ? 0.015 : 0.03);
    final ctl = (compact ? 0.78 : 1.0);
    final info = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(title, role: _TextRole.title, size: 16, maxLines: 2, height: 1.05),
        SizedBox(height: 3 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 10,
          weight: FontWeight.w500,
          color: primary,
          maxLines: 2,
        ),
        SizedBox(height: 4 * s),
        metaBlock(
          categoryColor: Colors.white.withValues(alpha: 0.55),
          genreColor: Colors.white.withValues(alpha: 0.42),
          descColor: Colors.white.withValues(alpha: 0.64),
          gap: 2.5,
        ),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        color: background,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(secondary, primary, 0.28)!,
            Color.lerp(secondary, background, 0.3)!,
            background,
          ],
          stops: const [0.0, 0.58, 1.0],
        ),
      ),
      padding: EdgeInsets.all(w * (compact ? 0.055 : 0.08)),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Colors.white.withValues(alpha: 0.6),
                size: 16 * s,
              ),
              const Spacer(),
              txt(
                'NOW PLAYING',
                role: _TextRole.label,
                size: 7,
                spacing: 1.4,
                color: Colors.white.withValues(alpha: 0.55),
                maxLines: 1,
              ),
              const Spacer(),
              Icon(
                Icons.more_horiz_rounded,
                color: Colors.white.withValues(alpha: 0.6),
                size: 16 * s,
              ),
            ],
          ),
          SizedBox(height: gap),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final reserve = showOverview ? 0.46 : 0.28;
                final topInset = design.textPosition == CardTextPosition.top
                    ? box.maxHeight * reserve
                    : 0.0;
                final bottomInset =
                    design.textPosition == CardTextPosition.bottom
                    ? box.maxHeight * reserve
                    : 0.0;
                final availH = math.max(
                  20.0,
                  box.maxHeight - topInset - bottomInset,
                );
                final artSide = math.min(box.maxWidth * 0.74, availH * 0.96);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      top: topInset + (availH - artSide) / 2,
                      left: (box.maxWidth - artSide) / 2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12 * s),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.45),
                              blurRadius: 18 * s,
                              offset: Offset(0, 8 * s),
                            ),
                          ],
                        ),
                        child: art(
                          width: artSide,
                          height: artSide,
                          radius: 12 * s,
                        ),
                      ),
                    ),
                    if (design.textPosition == CardTextPosition.middle)
                      Positioned.fill(child: textPositionScrim(alpha: 0.62)),
                    Positioned.fill(
                      child: Align(
                        alignment: textPositionAlignment,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: textPositionAlignment,
                          child: SizedBox(width: box.maxWidth, child: info),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SizedBox(height: gap),
          if (liveTimedLyrics.isNotEmpty) _liveLyrics(),
          if (liveTimedLyrics.isNotEmpty) SizedBox(height: gap),
          Stack(
            children: [
              Container(
                height: 3 * s,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2 * s),
                ),
              ),
              FractionallySizedBox(
                widthFactor: (audioPlaying || audioPosition > Duration.zero)
                    ? audioProgress.clamp(0.0, 1.0)
                    : 0.42,
                child: Container(
                  height: 3 * s,
                  decoration: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(2 * s),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: gap),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                Icons.shuffle_rounded,
                color: Colors.white.withValues(alpha: 0.55),
                size: 18 * s * ctl,
              ),
              Icon(
                Icons.skip_previous_rounded,
                color: Colors.white,
                size: 24 * s * ctl,
              ),
              Container(
                width: 38 * s * ctl,
                height: 38 * s * ctl,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  audioPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: background,
                  size: 24 * s * ctl,
                ),
              ),
              Icon(
                Icons.skip_next_rounded,
                color: Colors.white,
                size: 24 * s * ctl,
              ),
              Icon(
                Icons.repeat_rounded,
                color: Colors.white.withValues(alpha: 0.55),
                size: 18 * s * ctl,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _liveLyrics() {
    final current = timedLyricIndexAt(liveTimedLyrics, audioPosition);
    final visible = <TimedLyricLine>[
      if (current >= 0) liveTimedLyrics[current],
      if (current + 1 >= 0 && current + 1 < liveTimedLyrics.length)
        liveTimedLyrics[current + 1],
    ];
    if (visible.isEmpty) {
      return txt(
        'LYRICS WILL APPEAR DURING PLAYBACK',
        role: _TextRole.label,
        size: 7,
        spacing: 1.4,
        color: Colors.white.withValues(alpha: 0.42),
        maxLines: 1,
      );
    }
    return Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < visible.length; i++)
          Padding(
            padding: EdgeInsets.only(
              bottom: i == visible.length - 1 ? 0 : 4 * s,
            ),
            child: txt(
              visible[i].text,
              size: i == 0 ? 13 : 10,
              weight: i == 0 ? FontWeight.w700 : FontWeight.w500,
              color: i == 0
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.48),
              maxLines: 2,
            ),
          ),
      ],
    );
  }

  Widget _lyrics() {
    final timed = timedLyrics;
    final hasTimed = timed.isNotEmpty;
    final sourceLines = lines.where((line) => line.trim().isNotEmpty).toList();
    final preview =
        (sourceLines.isNotEmpty
                ? sourceLines
                : [for (final line in timed) line.text])
            .take(5)
            .toList();
    final compact = h < w;
    final activeTimedIndex = hasTimed
        ? timedLyricIndexAt(timed, audioPosition)
        : -1;
    var activeIndex = -1;
    if (hasTimed && activeTimedIndex >= 0 && preview.isNotEmpty) {
      final activeText = timed[activeTimedIndex].text.trim().toLowerCase();
      for (var i = 0; i < preview.length; i++) {
        if (preview[i].trim().toLowerCase() == activeText) {
          activeIndex = i;
          break;
        }
      }
    }
    final highlightIndex = hasTimed
        ? activeIndex
        : (preview.length > 1 ? 1 : (preview.length == 1 ? 0 : -1));
    return Container(
      color: rootBackground,
      padding: EdgeInsets.all(w * (compact ? 0.07 : 0.1)),
      child: Column(
        crossAxisAlignment: textCross,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10 * s),
                child: art(width: 46 * s, height: 46 * s),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: textCross,
                  children: [
                    txt(title, role: _TextRole.title, size: 13, maxLines: 2),
                    SizedBox(height: 3 * s),
                    txt(
                      subtitle,
                      role: _TextRole.subtitle,
                      size: 9,
                      color: primary,
                      weight: FontWeight.w500,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: h * (compact ? 0.04 : 0.06)),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                if (!box.hasBoundedHeight || box.maxHeight <= 0) {
                  return const SizedBox.shrink();
                }
                return Align(
                  alignment: textPositionAlignment,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: textPositionAlignment,
                    child: SizedBox(
                      width: box.maxWidth,
                      child: Column(
                        crossAxisAlignment: textCross,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          metaBlock(
                            categoryColor: Colors.white.withValues(alpha: 0.55),
                            genreColor: Colors.white.withValues(alpha: 0.42),
                            descColor: Colors.white.withValues(alpha: 0.64),
                            gap: 2.5,
                          ),
                          if (preview.isNotEmpty) SizedBox(height: 8 * s),
                          for (var index = 0; index < preview.length; index++)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: index == preview.length - 1 ? 0 : 8 * s,
                              ),
                              child: txt(
                                preview[index],
                                size: index == highlightIndex ? 19 : 12,
                                weight: index == highlightIndex
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: index == highlightIndex
                                    ? primary
                                    : Colors.white.withValues(
                                        alpha: hasTimed ? 0.42 : 0.55,
                                      ),
                                maxLines: index == highlightIndex
                                    ? 3
                                    : (hasTimed ? 2 : 1),
                                spacing: index == highlightIndex ? -0.6 : 0,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Align(
            alignment: textAlignAlignment,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasTimed) ...[
                  Icon(
                    Icons.graphic_eq_rounded,
                    size: 11 * s,
                    color: primary.withValues(alpha: 0.85),
                  ),
                  SizedBox(width: 4 * s),
                ],
                txt(
                  hasTimed ? 'SYNCED LYRICS' : 'LYRICS',
                  role: _TextRole.label,
                  size: 7,
                  spacing: 2,
                  color: Colors.white.withValues(alpha: 0.35),
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _visualizer() {
    const resting = [
      0.3,
      0.52,
      0.72,
      0.42,
      0.82,
      0.6,
      0.36,
      0.68,
      0.48,
      0.76,
      0.4,
      0.62,
      0.34,
      0.56,
      0.28,
      0.44,
    ];
    final hasLive = audioLive && audioBands.isNotEmpty;
    final heights = List<double>.generate(resting.length, (i) {
      if (!hasLive) return resting[i];
      final raw = audioBands.length == resting.length
          ? audioBands[i]
          : audioBands[(i * audioBands.length / resting.length).floor()];
      final value = raw.isFinite ? raw.clamp(0.0, 1.0).toDouble() : 0.0;
      return 0.12 + value * 0.88;
    });
    final spectrumLabel = audioUnavailable
        ? 'PREVIEW AUDIO UNAVAILABLE'
        : hasLive
        ? 'LIVE SPECTRUM'
        : audioPlaying
        ? 'PLAYING · NO SPECTRUM'
        : 'PLAY PREVIEW FOR SPECTRUM';
    final spectrumIcon = audioUnavailable
        ? Icons.music_off_rounded
        : Icons.graphic_eq_rounded;
    final restingBarColor = hasLive
        ? null
        : Colors.white.withValues(alpha: audioUnavailable ? 0.16 : 0.26);
    final compact = h < w;
    final barsHeight = h * (compact ? 0.2 : 0.3);
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(title, role: _TextRole.title, size: 19, maxLines: compact ? 1 : 2),
        SizedBox(height: 4 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 10,
          color: primary,
          weight: FontWeight.w500,
          maxLines: 2,
        ),
        SizedBox(height: 5 * s),
        metaBlock(
          categoryColor: Colors.white.withValues(alpha: 0.55),
          genreColor: Colors.white.withValues(alpha: 0.42),
          descColor: Colors.white.withValues(alpha: 0.64),
          gap: 2.5,
        ),
      ],
    );
    final scrim = scrimColor;
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: rootBackground),
        Opacity(
          opacity: 0.45,
          child: ClipRect(
            child: _blurFilter(
              radius: 26,
              child: Transform.scale(
                scale: 1.15,
                child: art(width: w, height: h, fit: BoxFit.cover),
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                scrim.withValues(alpha: 0.65),
                scrim.withValues(alpha: 0.78),
                scrim.withValues(alpha: 0.94),
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.all(w * (compact ? 0.06 : 0.09)),
          child: Column(
            crossAxisAlignment: textCross,
            children: [
              if (!compact) SizedBox(height: h * 0.04),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => Align(
                    alignment: textPositionAlignment,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: textPositionAlignment,
                      child: SizedBox(width: box.maxWidth, child: textBlock),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: barsHeight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < heights.length; i++)
                      Container(
                        width: w * 0.034,
                        height: barsHeight * heights[i],
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3 * s),
                          color: restingBarColor,
                          gradient: restingBarColor == null
                              ? LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [secondary, primary],
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: h * (compact ? 0.02 : 0.03)),
              Row(
                children: [
                  Icon(
                    spectrumIcon,
                    color: hasLive
                        ? primary
                        : primary.withValues(
                            alpha: audioUnavailable ? 0.45 : 0.65,
                          ),
                    size: 16 * s,
                  ),
                  SizedBox(width: 6 * s),
                  Flexible(
                    child: txt(
                      spectrumLabel,
                      role: _TextRole.label,
                      size: 7,
                      spacing: 1.6,
                      color: Colors.white.withValues(
                        alpha: hasLive ? 0.62 : 0.42,
                      ),
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _recordCollector() {
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(
          title,
          role: _TextRole.title,
          size: 15,
          maxLines: 2,
          height: 1.0,
          spacing: -0.4,
        ),
        SizedBox(height: 4 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 8.5,
          color: primary,
          weight: FontWeight.w600,
          maxLines: 2,
        ),
        SizedBox(height: 5 * s),
        metaBlock(
          categoryColor: Colors.white.withValues(alpha: 0.55),
          genreColor: Colors.white.withValues(alpha: 0.42),
          descColor: Colors.white.withValues(alpha: 0.64),
          gap: 2.5,
        ),
      ],
    );
    return Container(
      color: rootBackground,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (var i = 2; i >= 0; i--)
            Positioned(
              left: w * (0.1 + i * 0.075),
              top: h * (0.09 + (2 - i) * 0.025),
              child: Transform.rotate(
                angle: (i - 1) * 0.06,
                child: Container(
                  width: w * 0.58,
                  height: w * 0.58,
                  decoration: BoxDecoration(
                    color: Color.lerp(
                      primary,
                      secondary,
                      i / 2,
                    )!.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(6 * s),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.25),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 10 * s,
                        offset: Offset(0, 4 * s),
                      ),
                    ],
                  ),
                  child: i == 0
                      ? Padding(
                          padding: EdgeInsets.all(w * 0.03),
                          child: art(radius: 3 * s),
                        )
                      : null,
                ),
              ),
            ),
          Positioned.fill(child: textPositionScrim(alpha: 0.84)),
          Positioned(
            right: w * 0.08,
            top: h * 0.1,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 10 * s,
                vertical: 16 * s,
              ),
              decoration: BoxDecoration(
                color: scrimColor.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(4 * s),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: RotatedBox(
                quarterTurns: 1,
                child: txt(
                  'SHOWCARD ARCHIVE',
                  role: _TextRole.label,
                  size: 6.5,
                  spacing: 1.8,
                  color: Colors.white.withValues(alpha: 0.55),
                  maxLines: 1,
                  applyAlign: false,
                ),
              ),
            ),
          ),
          overlayText(
            textBlock,
            padding: EdgeInsets.fromLTRB(
              w * 0.09,
              h * 0.06,
              w * 0.09,
              h * 0.055,
            ),
          ),
        ],
      ),
    );
  }

  Widget _poster() {
    final scrim = scrimColor;
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: textAlignAlignment,
          child: Container(width: 26 * s, height: 2 * s, color: primary),
        ),
        SizedBox(height: 8 * s),
        txt(
          title,
          role: _TextRole.title,
          size: 25,
          spacing: -0.8,
          maxLines: 3,
          height: 0.95,
        ),
        SizedBox(height: 6 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 8.5,
          spacing: 2,
          weight: FontWeight.w600,
          color: Colors.white.withValues(alpha: 0.7),
          maxLines: 1,
        ),
        SizedBox(height: 6 * s),
        metaBlock(
          categoryColor: Colors.white.withValues(alpha: 0.62),
          genreColor: Colors.white.withValues(alpha: 0.5),
          descColor: Colors.white.withValues(alpha: 0.72),
          gap: 3,
        ),
      ],
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: rootBackground),
        art(width: w, height: h),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                scrim.withValues(alpha: 0.2),
                scrim.withValues(alpha: 0.96),
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
          ),
        ),
        overlayText(
          textBlock,
          padding: EdgeInsets.fromLTRB(w * 0.1, h * 0.08, w * 0.1, h * 0.075),
        ),
      ],
    );
  }

  Widget _filmRoll() {
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(
          title,
          role: _TextRole.title,
          size: 14,
          color: primary,
          maxLines: 2,
          height: 1.05,
          spacing: -0.3,
        ),
        SizedBox(height: 3 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 7.5,
          weight: FontWeight.w500,
          color: Colors.white.withValues(alpha: 0.6),
          maxLines: 1,
        ),
        SizedBox(height: 4 * s),
        metaBlock(
          categoryColor: Colors.white.withValues(alpha: 0.55),
          genreColor: Colors.white.withValues(alpha: 0.42),
          descColor: Colors.white.withValues(alpha: 0.64),
          gap: 2.5,
        ),
      ],
    );
    return Container(
      color: rootBackground,
      child: Stack(
        children: [
          Align(
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 5 * s),
                    child: Container(
                      width: w * 0.64,
                      height: h * 0.24,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1B1A18),
                        border: Border.all(color: Colors.black),
                        borderRadius: BorderRadius.circular(2 * s),
                      ),
                      child: i == 1
                          ? art(width: w * 0.64, height: h * 0.24)
                          : Opacity(
                              opacity: 0.35,
                              child: art(width: w * 0.64, height: h * 0.24),
                            ),
                    ),
                  ),
              ],
            ),
          ),
          for (final side in [Alignment.centerLeft, Alignment.centerRight])
            Align(
              alignment: side,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: w * 0.07),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(
                    9,
                    (_) => Container(
                      width: 7 * s,
                      height: 10 * s,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(1.5 * s),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned.fill(child: textPositionScrim(alpha: 0.78)),
          overlayText(
            textBlock,
            padding: EdgeInsets.fromLTRB(w * 0.2, h * 0.05, w * 0.2, h * 0.045),
          ),
        ],
      ),
    );
  }

  Widget _ticket() {
    return Container(
      color: rootBackground,
      child: Center(
        child: LayoutBuilder(
          builder: (context, box) {
            final ticketH = box.maxHeight * 0.78;
            final artSide = math.min(box.maxWidth * 0.2, ticketH * 0.55);
            final hole = 16 * s;
            return Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: box.maxWidth,
                  child: Row(
                    children: [
                      Expanded(
                        flex: 7,
                        child: Container(
                          height: ticketH,
                          decoration: BoxDecoration(
                            color: Color.lerp(background, primary, 0.12),
                            borderRadius: BorderRadius.horizontal(
                              left: Radius.circular(10 * s),
                            ),
                            border: Border.all(
                              color: primary.withValues(alpha: 0.4),
                            ),
                          ),
                          padding: EdgeInsets.all(w * 0.035),
                          child: LayoutBuilder(
                            builder: (context, inner) => Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Center(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(5 * s),
                                    child: art(width: artSide, height: artSide),
                                  ),
                                ),
                                SizedBox(width: w * 0.035),
                                Expanded(
                                  child: LayoutBuilder(
                                    builder: (context, textBox) {
                                      final textWidth = math.max(
                                        0.0,
                                        textBox.maxWidth,
                                      );
                                      return Align(
                                        alignment: textPositionAlignment,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: textPositionAlignment,
                                          child: SizedBox(
                                            width: textWidth,
                                            child: Column(
                                              crossAxisAlignment: textCross,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                txt(
                                                  'ADMIT ONE',
                                                  role: _TextRole.label,
                                                  size: 7,
                                                  spacing: 1.8,
                                                  color: primary,
                                                  maxLines: 1,
                                                ),
                                                SizedBox(height: 4 * s),
                                                txt(
                                                  title,
                                                  role: _TextRole.title,
                                                  size: 15,
                                                  maxLines: 2,
                                                  height: 1.0,
                                                ),
                                                SizedBox(height: 4 * s),
                                                txt(
                                                  subtitle,
                                                  role: _TextRole.subtitle,
                                                  size: 8,
                                                  weight: FontWeight.w500,
                                                  color: Colors.white
                                                      .withValues(alpha: 0.6),
                                                  maxLines: 1,
                                                ),
                                                SizedBox(height: 4 * s),
                                                metaBlock(
                                                  scale: 0.85,
                                                  categoryColor: Colors.white
                                                      .withValues(alpha: 0.55),
                                                  genreColor: Colors.white
                                                      .withValues(alpha: 0.42),
                                                  descColor: Colors.white
                                                      .withValues(alpha: 0.64),
                                                  gap: 2,
                                                  maxDescLines: 2,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: w * 0.03,
                        height: ticketH,
                        child: CustomPaint(
                          painter: _PerforationPainter(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Container(
                          height: ticketH,
                          decoration: BoxDecoration(
                            color: primary,
                            borderRadius: BorderRadius.horizontal(
                              right: Radius.circular(10 * s),
                            ),
                          ),
                          child: RotatedBox(
                            quarterTurns: 1,
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: txt(
                                  'SHOWCARD · CINEMA',
                                  size: 7.5,
                                  spacing: 2,
                                  color: Colors.black,
                                  maxLines: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: w * 0.7,
                  child: Container(
                    width: hole,
                    height: hole,
                    decoration: BoxDecoration(
                      color: rootBackground,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _editorialReview() {
    final compact = h < w;
    return Container(
      color: rootBackground,
      padding: EdgeInsets.all(w * (compact ? 0.06 : 0.09)),
      child: LayoutBuilder(
        builder: (context, box) => Column(
          crossAxisAlignment: textCross,
          children: [
            Row(
              children: [
                Expanded(
                  child: txt(
                    'THE REVIEW',
                    role: _TextRole.label,
                    size: 8,
                    spacing: 2.2,
                    color: primary,
                    maxLines: 1,
                  ),
                ),
                Row(
                  children: List.generate(
                    5,
                    (i) => Icon(
                      i < 4 ? Icons.star_rounded : Icons.star_border_rounded,
                      size: 11 * s,
                      color: secondary,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 5 * s),
            Container(height: 1, color: Colors.white.withValues(alpha: 0.18)),
            SizedBox(height: h * (compact ? 0.025 : 0.04)),
            ..._editorialReviewBody(box, compact),
          ],
        ),
      ),
    );
  }

  List<Widget> _editorialReviewBody(BoxConstraints box, bool compact) {
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(title, role: _TextRole.title, size: 20, height: 1.0, maxLines: 2),
        SizedBox(height: 5 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 9,
          color: secondary,
          weight: FontWeight.w600,
          maxLines: 2,
        ),
        SizedBox(height: 5 * s),
        metaBlock(
          categoryColor: Colors.white.withValues(alpha: 0.55),
          genreColor: Colors.white.withValues(alpha: 0.42),
          descColor: Colors.white.withValues(alpha: 0.64),
          gap: 2.5,
        ),
        SizedBox(height: h * 0.025),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28 * s,
              height: 28 * s,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: secondary,
                borderRadius: BorderRadius.circular(3 * s),
              ),
              child: txt(
                title.isNotEmpty ? title[0].toUpperCase() : 'A',
                size: 18,
                color: Colors.white,
                maxLines: 1,
              ),
            ),
            SizedBox(width: 8 * s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final factor in [1.0, 0.92, 0.97, 0.6])
                    Padding(
                      padding: EdgeInsets.only(bottom: 5 * s),
                      child: bar(
                        factor * 0.52,
                        heightFactor: 3.4,
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
    Widget scaledText() => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: textPositionAlignment,
      child: SizedBox(width: box.maxWidth, child: textBlock),
    );
    Widget artStage() => SizedBox(
      width: double.infinity,
      child: art(radius: 2 * s),
    );
    final artFlex = compact ? 2 : 3;
    final textFlex = compact ? 3 : 2;
    final gap = SizedBox(height: h * (compact ? 0.02 : 0.035));
    return switch (design.textPosition) {
      CardTextPosition.top => [
        Flexible(flex: textFlex, child: scaledText()),
        gap,
        Expanded(flex: artFlex, child: artStage()),
      ],
      CardTextPosition.middle => [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              artStage(),
              Positioned.fill(child: textPositionScrim(alpha: 0.78)),
              Center(child: scaledText()),
            ],
          ),
        ),
      ],
      CardTextPosition.bottom => [
        Expanded(flex: artFlex, child: artStage()),
        gap,
        Flexible(flex: textFlex, child: scaledText()),
      ],
    };
  }

  Widget _minimalFilm() {
    final compact = h < w;
    return Container(
      color: rootBackground,
      padding: EdgeInsets.all(w * (compact ? 0.08 : 0.11)),
      child: LayoutBuilder(
        builder: (context, box) {
          final posterSide = math.min(w * 0.42, box.maxHeight * 0.42);
          return Column(
            crossAxisAlignment: textCross,
            children: [
              Align(
                alignment: textAlignAlignment,
                child: Container(
                  width: 18 * s,
                  height: 1.5 * s,
                  color: primary,
                ),
              ),
              SizedBox(height: h * (compact ? 0.025 : 0.04)),
              Align(
                alignment: textAlignAlignment,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2 * s),
                  child: art(width: posterSide, height: posterSide * 1.3),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: textPositionAlignment,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: textPositionAlignment,
                    child: SizedBox(
                      width: box.maxWidth,
                      child: Column(
                        crossAxisAlignment: textCross,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          txt(
                            title,
                            role: _TextRole.title,
                            size: 17,
                            weight: FontWeight.w300,
                            spacing: -0.4,
                            maxLines: 2,
                            height: 1.15,
                          ),
                          SizedBox(height: 6 * s),
                          Container(
                            height: 1,
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                          SizedBox(height: 6 * s),
                          Row(
                            children: [
                              Expanded(
                                child: txt(
                                  subtitle,
                                  role: _TextRole.subtitle,
                                  size: 8,
                                  weight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.5),
                                  maxLines: 1,
                                ),
                              ),
                              SizedBox(width: 6 * s),
                              txt(
                                'FILM CARD',
                                role: _TextRole.label,
                                size: 6.5,
                                spacing: 1.8,
                                color: Colors.white.withValues(alpha: 0.35),
                                maxLines: 1,
                              ),
                            ],
                          ),
                          SizedBox(height: 5 * s),
                          metaBlock(
                            categoryColor: Colors.white.withValues(alpha: 0.55),
                            genreColor: Colors.white.withValues(alpha: 0.42),
                            descColor: Colors.white.withValues(alpha: 0.64),
                            gap: 2.5,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _gameCollectible() {
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(title, role: _TextRole.title, size: 14, maxLines: 2),
        SizedBox(height: 4 * s),
        Row(
          mainAxisAlignment: textMain,
          children: [
            Icon(Icons.videogame_asset_rounded, size: 10 * s, color: primary),
            SizedBox(width: 4 * s),
            Flexible(
              child: txt(
                subtitle,
                role: _TextRole.subtitle,
                size: 8,
                weight: FontWeight.w600,
                color: primary,
                maxLines: 2,
              ),
            ),
          ],
        ),
        SizedBox(height: 4 * s),
        metaBlock(
          categoryColor: Colors.white.withValues(alpha: 0.55),
          genreColor: Colors.white.withValues(alpha: 0.42),
          descColor: Colors.white.withValues(alpha: 0.64),
          gap: 2.5,
        ),
      ],
    );
    final artPane = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14 * s),
        border: Border.all(
          color: primary.withValues(alpha: 0.55),
          width: 1.4 * s,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.12),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        boxShadow: [
          BoxShadow(color: primary.withValues(alpha: 0.25), blurRadius: 22 * s),
        ],
      ),
      padding: EdgeInsets.all(w * 0.04),
      child: art(radius: 8 * s),
    );
    Widget scaledText() => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: textPositionAlignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: w * 0.82),
        child: textBlock,
      ),
    );
    final middle = design.textPosition == CardTextPosition.middle;
    return Container(
      decoration: BoxDecoration(
        color: rootBackground,
        gradient: RadialGradient(
          center: const Alignment(0, -0.4),
          radius: 0.9,
          colors: [secondary.withValues(alpha: 0.32), rootBackground],
        ),
      ),
      padding: EdgeInsets.all(w * 0.09),
      child: Column(
        crossAxisAlignment: textCross,
        children: [
          if (design.textPosition == CardTextPosition.top) ...[
            Flexible(child: scaledText()),
            SizedBox(height: h * 0.025),
          ],
          if (middle)
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  artPane,
                  Positioned.fill(child: textPositionScrim(alpha: 0.78)),
                  Center(child: scaledText()),
                ],
              ),
            )
          else
            Expanded(flex: 3, child: artPane),
          if (design.textPosition == CardTextPosition.bottom) ...[
            SizedBox(height: h * 0.03),
            Flexible(child: scaledText()),
          ],
        ],
      ),
    );
  }

  Widget _holoCard() {
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(title, role: _TextRole.title, size: 12, maxLines: 2),
        SizedBox(height: 3 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 7.5,
          color: Colors.white.withValues(alpha: 0.55),
          weight: FontWeight.w500,
          maxLines: 1,
        ),
        SizedBox(height: 4 * s),
        metaBlock(
          scale: 0.85,
          categoryColor: Colors.white.withValues(alpha: 0.6),
          genreColor: Colors.white.withValues(alpha: 0.48),
          descColor: Colors.white.withValues(alpha: 0.68),
          gap: 2,
        ),
      ],
    );
    return Container(
      color: rootBackground,
      padding: EdgeInsets.all(w * 0.07),
      child: Transform.rotate(
        angle: -0.04,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12 * s),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1.3 * s,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                secondary.withValues(alpha: 0.35),
                rootBackground,
                primary.withValues(alpha: 0.3),
              ],
            ),
          ),
          padding: EdgeInsets.all(w * 0.045),
          child: Column(
            crossAxisAlignment: textCross,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  txt(
                    'HOLO RARE',
                    role: _TextRole.label,
                    size: 6.5,
                    spacing: 1.8,
                    color: primary,
                    maxLines: 1,
                  ),
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 11 * s,
                    color: secondary,
                  ),
                ],
              ),
              SizedBox(height: 6 * s),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => Stack(
                    fit: StackFit.expand,
                    children: [
                      art(radius: 6 * s),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6 * s),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(alpha: 0.0),
                                  Colors.white.withValues(alpha: 0.22),
                                  Colors.white.withValues(alpha: 0.0),
                                  primary.withValues(alpha: 0.18),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (design.textPosition == CardTextPosition.top)
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6 * s),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  scrimColor.withValues(alpha: 0.75),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.6],
                              ),
                            ),
                          ),
                        )
                      else if (design.textPosition == CardTextPosition.middle)
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6 * s),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  scrimColor.withValues(alpha: 0.72),
                                  Colors.transparent,
                                ],
                                stops: const [0.22, 0.5, 0.78],
                              ),
                            ),
                          ),
                        )
                      else
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6 * s),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  scrimColor.withValues(alpha: 0.78),
                                ],
                                stops: const [0.4, 1.0],
                              ),
                            ),
                          ),
                        ),
                      Positioned.fill(
                        child: Padding(
                          padding: EdgeInsets.all(4 * s),
                          child: Align(
                            alignment: textPositionAlignment,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: textPositionAlignment,
                              child: SizedBox(
                                width: box.maxWidth - 8 * s,
                                child: textBlock,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 8 * s),
              Row(
                children: [
                  Expanded(child: _statBar('ATK', 0.78, primary)),
                  SizedBox(width: 6 * s),
                  Expanded(child: _statBar('DEF', 0.56, secondary)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statBar(String label, double value, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      txt(
        label,
        size: 5.5,
        spacing: 1,
        color: Colors.white.withValues(alpha: 0.5),
        maxLines: 1,
      ),
      SizedBox(height: 2 * s),
      Stack(
        children: [
          Container(
            height: 3.5 * s,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(2 * s),
            ),
          ),
          FractionallySizedBox(
            widthFactor: value,
            child: Container(
              height: 3.5 * s,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2 * s),
              ),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _gameCover() {
    final scrim = scrimColor;
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(
          title,
          role: _TextRole.title,
          size: 22,
          spacing: -0.6,
          height: 0.95,
          maxLines: 2,
        ),
        SizedBox(height: 6 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 8.5,
          weight: FontWeight.w600,
          color: primary,
          maxLines: 2,
        ),
        SizedBox(height: 6 * s),
        metaBlock(
          categoryColor: Colors.white.withValues(alpha: 0.62),
          genreColor: Colors.white.withValues(alpha: 0.5),
          descColor: Colors.white.withValues(alpha: 0.72),
          gap: 3,
        ),
      ],
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: rootBackground),
        art(width: w, height: h),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                scrim.withValues(alpha: 0.85),
                Colors.transparent,
                scrim.withValues(alpha: 0.9),
              ],
              stops: const [0, 0.35, 1],
            ),
          ),
        ),
        Positioned(
          top: h * 0.06,
          left: w * 0.08,
          right: w * 0.08,
          child: Align(
            alignment: Alignment(
              textAlign == TextAlign.right
                  ? 1
                  : (textAlign == TextAlign.center ? 0 : -1),
              -1,
            ),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 10 * s,
                vertical: 5 * s,
              ),
              decoration: BoxDecoration(
                border: Border.all(color: primary),
                borderRadius: BorderRadius.circular(3 * s),
              ),
              child: txt(
                'GAME EDITION',
                role: _TextRole.label,
                size: 7,
                spacing: 1.8,
                color: primary,
                maxLines: 1,
                applyAlign: false,
              ),
            ),
          ),
        ),
        overlayText(
          textBlock,
          padding: EdgeInsets.fromLTRB(w * 0.08, h * 0.07, w * 0.08, h * 0.065),
        ),
      ],
    );
  }

  Widget _achievement() {
    final compact = h < w;
    return Container(
      color: rootBackground,
      padding: EdgeInsets.all(w * (compact ? 0.06 : 0.08)),
      child: LayoutBuilder(
        builder: (context, box) {
          final ring = math.min(108 * s, math.max(24.0, box.maxHeight * 0.42));
          final ratio = ring / (108 * s);
          final stroke = 5 * s * ratio;
          return Align(
            alignment: textPositionAlignment,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: textPositionAlignment,
              child: SizedBox(
                width: box.maxWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: textCross,
                  children: [
                    Align(
                      alignment: Alignment.center,
                      child: SizedBox(
                        width: ring,
                        height: ring,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.1),
                                  width: stroke,
                                ),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: primary,
                                  width: stroke,
                                ),
                              ),
                            ),
                            Container(
                              width: ring * 0.65,
                              height: ring * 0.65,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [primary, secondary],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: primary.withValues(alpha: 0.4),
                                    blurRadius: 18 * s * ratio,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.emoji_events_rounded,
                                color: background,
                                size: ring * 0.31,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: math.min(h * 0.05, 8 * s)),
                    txt(
                      'ACHIEVEMENT UNLOCKED',
                      role: _TextRole.label,
                      size: 7.5,
                      spacing: 2,
                      color: primary,
                      maxLines: 1,
                    ),
                    SizedBox(height: 6 * s),
                    txt(title, role: _TextRole.title, size: 17, maxLines: 2),
                    SizedBox(height: 4 * s),
                    txt(
                      subtitle,
                      role: _TextRole.subtitle,
                      size: 9,
                      weight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.55),
                      maxLines: 2,
                    ),
                    SizedBox(height: 5 * s),
                    metaBlock(
                      categoryColor: Colors.white.withValues(alpha: 0.55),
                      genreColor: Colors.white.withValues(alpha: 0.42),
                      descColor: Colors.white.withValues(alpha: 0.64),
                      gap: 2.5,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _classicCard() {
    final categoryRaw = media?.displayType ?? template.family.label;
    final category = switch (design.textCase) {
      CardTextCase.lower => categoryRaw.toLowerCase(),
      _ => categoryRaw.toUpperCase(),
    };
    final genreText = (media?.genres ?? template.tags.join(' · ')).trim();
    final overview = (design.overview?.trim().isNotEmpty ?? false)
        ? design.overview!.trim()
        : (media?.overview.trim() ?? '');
    final textColor = Color(design.textColor ?? 0xFFFFFFFF);
    String cased(String value) => switch (design.textCase) {
      CardTextCase.none => value,
      CardTextCase.upper => value.toUpperCase(),
      CardTextCase.lower => value.toLowerCase(),
    };
    final c = math.min(w / 380, h / 675.57);

    Widget buildBackground() {
      switch (design.backgroundType) {
        case CardBackgroundType.template:
        case CardBackgroundType.blur:
          final isTemplate =
              design.backgroundType == CardBackgroundType.template;
          return Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: background),
              if (artUrl != null && artUrl!.isNotEmpty)
                Opacity(
                  opacity: isTemplate ? 0.7 : design.backgroundOpacity,
                  child: ClipRect(
                    child: _blurFilter(
                      radius: isTemplate ? 30 : design.backgroundBlur,
                      child: Transform.scale(
                        scale: isTemplate ? 1.5 : design.backgroundZoom,
                        child: art(width: w, height: h, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                ),
            ],
          );
        case CardBackgroundType.solid:
          return Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: background),
              Opacity(
                opacity: design.backgroundOpacity,
                child: ColoredBox(color: Color(design.solidColor)),
              ),
            ],
          );
        case CardBackgroundType.gradient:
          return Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: background),
              Opacity(
                opacity: design.backgroundOpacity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(design.bgGradientStart),
                        Color(design.bgGradientEnd),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
      }
    }

    final align = switch (design.textAlign) {
      CardTextAlign.left => TextAlign.left,
      CardTextAlign.center => TextAlign.center,
      CardTextAlign.right => TextAlign.right,
    };
    final crossAlign = switch (design.textAlign) {
      CardTextAlign.left => CrossAxisAlignment.start,
      CardTextAlign.center => CrossAxisAlignment.center,
      CardTextAlign.right => CrossAxisAlignment.end,
    };
    final mappedFont = switch (design.font) {
      CardFontChoice.template => null,
      CardFontChoice.sans => 'sans-serif',
      CardFontChoice.serif => 'serif',
      CardFontChoice.mono => 'monospace',
    };
    final titleFont = mappedFont ?? 'Bricolage Grotesque';
    final bodyFont = design.applyFontToAll
        ? (mappedFont ?? 'Bricolage Grotesque')
        : null;

    Widget styled(String value, TextStyle style) {
      final text = cased(value);
      final child = Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: align,
        style: style,
      );
      if (!design.useGradientText) return child;
      return ShaderMask(
        shaderCallback: (bounds) => LinearGradient(
          colors: [Color(design.gradientStart), Color(design.gradientEnd)],
        ).createShader(bounds),
        blendMode: BlendMode.srcIn,
        child: child,
      );
    }

    final titleText = styled(
      title,
      TextStyle(
        color: design.useGradientText ? Colors.white : textColor,
        fontSize: design.titleSize * c * design.textScale,
        fontFamily: titleFont,
        fontFamilyFallback: const ['Roboto', 'sans-serif'],
        fontWeight: FontWeight.w900,
        height: 1.05,
        letterSpacing: design.letterSpacing * c,
      ),
    );
    Color labelColor(double alpha) => textColor.withValues(alpha: alpha);

    return Container(
      decoration: BoxDecoration(color: background),
      child: Stack(
        fit: StackFit.expand,
        children: [
          buildBackground(),
          Center(
            child: FractionallySizedBox(
              widthFactor: 0.85,
              heightFactor: 0.85,
              child: Container(
                padding: EdgeInsets.all(22.8 * c),
                decoration: BoxDecoration(
                  color: design.backgroundType == CardBackgroundType.template
                      ? const Color(0x1FFFFFFF)
                      : Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(design.windowCorner * c),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, inner) {
                    final innerW = inner.maxWidth;
                    final innerH = inner.maxHeight;
                    final padTop = 19 * c;
                    final descLines = h >= w ? 4 : 2;
                    var textNeed =
                        design.titleSize * c * design.textScale * 1.05 * 2;
                    if (subtitle.trim().isNotEmpty) {
                      textNeed +=
                          2 * c +
                          design.subtitleSize * c * design.textScale * 1.15;
                    }
                    textNeed += h * 0.02;
                    textNeed += math.max(
                      design.categorySize * c * design.textScale * 1.25,
                      2 * c,
                    );
                    if (genreText.isNotEmpty) {
                      textNeed +=
                          4 * c +
                          design.genresSize * c * design.textScale * 1.25;
                    }
                    if (design.showDescription && overview.isNotEmpty) {
                      textNeed +=
                          8 * c +
                          design.descSize *
                              c *
                              design.textScale *
                              1.4 *
                              descLines;
                    }
                    textNeed += 6 * c;
                    final roomForPoster = innerH - padTop - textNeed;
                    final posterH = math.min(
                      design.frameHeight * c,
                      math.max(innerH * 0.4, roomForPoster),
                    );
                    final textBlock = SizedBox(
                      width: innerW,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: crossAlign,
                        children: [
                          SizedBox(width: double.infinity, child: titleText),
                          if (subtitle.trim().isNotEmpty) ...[
                            SizedBox(height: 2 * c),
                            SizedBox(
                              width: double.infinity,
                              child: Text(
                                cased(subtitle),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: align,
                                style: TextStyle(
                                  color: labelColor(0.4),
                                  fontSize:
                                      design.subtitleSize *
                                      c *
                                      design.textScale,
                                  fontFamily: bodyFont,
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                  letterSpacing: design.letterSpacing * c,
                                ),
                              ),
                            ),
                          ],
                          SizedBox(height: h * 0.02),
                          SizedBox(
                            width: double.infinity,
                            child: _classicCategoryRow(
                              category,
                              align: align,
                              color: labelColor(0.6),
                              lineColor: labelColor(0.2),
                              fontSize:
                                  design.categorySize * c * design.textScale,
                              fontFamily: bodyFont,
                              scale: c,
                            ),
                          ),
                          if (genreText.isNotEmpty) ...[
                            SizedBox(height: 4 * c),
                            SizedBox(
                              width: double.infinity,
                              child: Text(
                                cased(genreText),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: align,
                                style: TextStyle(
                                  color: labelColor(0.3),
                                  fontSize:
                                      design.genresSize * c * design.textScale,
                                  fontFamily: bodyFont,
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                  letterSpacing:
                                      design.letterSpacing * c + 1 * c,
                                ),
                              ),
                            ),
                          ],
                          if (design.showDescription &&
                              overview.isNotEmpty) ...[
                            SizedBox(height: 8 * c),
                            Align(
                              alignment:
                                  design.textAlign == CardTextAlign.center
                                  ? Alignment.center
                                  : design.textAlign == CardTextAlign.right
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Text(
                                cased(overview),
                                maxLines: descLines,
                                overflow: TextOverflow.ellipsis,
                                textAlign: align,
                                style: TextStyle(
                                  color: labelColor(0.6),
                                  fontSize:
                                      design.descSize * c * design.textScale,
                                  fontFamily: bodyFont,
                                  fontWeight: FontWeight.w500,
                                  height: 1.4,
                                  letterSpacing: design.letterSpacing * c,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                    final textBoxAlign = switch (design.textPosition) {
                      CardTextPosition.top => Alignment.topCenter,
                      CardTextPosition.middle => Alignment.center,
                      CardTextPosition.bottom => Alignment.bottomCenter,
                    };
                    return Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: posterH,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(
                                design.posterCorner * c,
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.1),
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                design.posterCorner * c,
                              ),
                              child: artUrl != null && artUrl!.isNotEmpty
                                  ? Transform.translate(
                                      offset: Offset(
                                        design.posterX * c,
                                        design.posterY * c,
                                      ),
                                      child: Transform.scale(
                                        scale: design.posterScale,
                                        child: art(
                                          width: innerW,
                                          height: posterH,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    )
                                  : Center(
                                      child: Icon(
                                        artIcon,
                                        size: 40 * c,
                                        color: Colors.white.withValues(
                                          alpha: 0.28,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(top: padTop),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: textBoxAlign,
                              child: textBlock,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _classicCategoryRow(
    String category, {
    required TextAlign align,
    required Color color,
    required Color lineColor,
    required double fontSize,
    required double scale,
    String? fontFamily,
  }) {
    final lineBefore =
        design.showCategoryLine &&
        (align == TextAlign.center || align == TextAlign.right);
    final lineAfter =
        design.showCategoryLine &&
        (align == TextAlign.center || align == TextAlign.left);
    final label = Text(
      category,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontFamily: fontFamily,
        fontWeight: FontWeight.w900,
        letterSpacing: 3 * scale,
      ),
    );
    if (!design.showCategoryLine) {
      return Align(
        alignment: align == TextAlign.center
            ? Alignment.center
            : align == TextAlign.right
            ? Alignment.centerRight
            : Alignment.centerLeft,
        child: label,
      );
    }
    return Row(
      mainAxisAlignment: align == TextAlign.center
          ? MainAxisAlignment.center
          : align == TextAlign.right
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      children: [
        if (lineBefore)
          Expanded(
            child: Container(
              height: 1,
              margin: EdgeInsets.only(right: 12 * scale),
              color: lineColor,
            ),
          ),
        Flexible(fit: FlexFit.loose, child: label),
        if (lineAfter)
          Expanded(
            child: Container(
              height: 1,
              margin: EdgeInsets.only(left: 12 * scale),
              color: lineColor,
            ),
          ),
      ],
    );
  }

  Widget _moodboard() {
    Widget tile({
      required double left,
      required double top,
      required double size,
      double angle = 0,
      bool hasArt = true,
      Color? fill,
    }) => Positioned(
      left: w * left,
      top: h * top,
      child: Transform.rotate(
        angle: angle,
        child: Container(
          width: w * size,
          height: w * size,
          decoration: BoxDecoration(
            color: fill ?? Color.lerp(primary, secondary, 0.4),
            borderRadius: BorderRadius.circular(4 * s),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 8 * s,
                offset: Offset(0, 3 * s),
              ),
            ],
          ),
          child: hasArt
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(4 * s),
                  child: Padding(padding: EdgeInsets.all(3 * s), child: art()),
                )
              : null,
        ),
      ),
    );
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(
          title,
          role: _TextRole.title,
          size: 14,
          maxLines: 2,
          height: 1.0,
          spacing: -0.3,
        ),
        SizedBox(height: 3 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 7.5,
          weight: FontWeight.w500,
          color: Colors.white.withValues(alpha: 0.68),
          maxLines: 1,
        ),
        SizedBox(height: 4 * s),
        metaBlock(
          scale: 0.85,
          categoryColor: Colors.white.withValues(alpha: 0.62),
          genreColor: Colors.white.withValues(alpha: 0.5),
          descColor: Colors.white.withValues(alpha: 0.68),
          gap: 2,
        ),
      ],
    );
    final scrim = scrimColor;
    return Container(
      color: rootBackground,
      child: Stack(
        children: [
          tile(left: 0.08, top: 0.07, size: 0.46, angle: -0.05),
          tile(
            left: 0.5,
            top: 0.12,
            size: 0.4,
            angle: 0.07,
            fill: primary.withValues(alpha: 0.85),
            hasArt: false,
          ),
          tile(
            left: 0.14,
            top: 0.47,
            size: 0.4,
            angle: 0.04,
            fill: secondary.withValues(alpha: 0.8),
            hasArt: false,
          ),
          tile(left: 0.5, top: 0.52, size: 0.42, angle: -0.06),
          Positioned(
            left: w * 0.12,
            top: h * 0.028,
            child: Transform.rotate(
              angle: -0.2,
              child: Container(
                width: 42 * s,
                height: 12 * s,
                color: Colors.white.withValues(alpha: 0.35),
              ),
            ),
          ),
          Positioned(
            left: w * 0.54,
            top: h * 0.07,
            child: Transform.rotate(
              angle: 0.16,
              child: Container(
                width: 42 * s,
                height: 12 * s,
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: switch (design.textPosition) {
                  CardTextPosition.top => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [scrim.withValues(alpha: 0.82), Colors.transparent],
                    stops: const [0.0, 0.5],
                  ),
                  CardTextPosition.middle => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      scrim.withValues(alpha: 0.78),
                      Colors.transparent,
                    ],
                    stops: const [0.2, 0.5, 0.8],
                  ),
                  CardTextPosition.bottom => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, scrim.withValues(alpha: 0.84)],
                    stops: const [0.5, 1.0],
                  ),
                },
              ),
            ),
          ),
          overlayText(textBlock, padding: EdgeInsets.all(w * 0.08)),
        ],
      ),
    );
  }

  Widget _scrapbook() {
    final cardW = w * 0.68;
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(
          title,
          role: _TextRole.title,
          size: 13,
          color: const Color(0xFF2A2420),
          weight: FontWeight.w600,
          style: FontStyle.italic,
          maxLines: 2,
          family: 'serif',
        ),
        SizedBox(height: 2 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 8,
          color: const Color(0xFF6A5F55),
          weight: FontWeight.w500,
          maxLines: 2,
          family: 'serif',
        ),
        SizedBox(height: 4 * s),
        metaBlock(
          scale: 0.82,
          categoryColor: const Color(0xFF4A4038),
          genreColor: const Color(0xFF6A5F55),
          descColor: const Color(0xFF4A4038),
          lineColor: const Color(0x554A4038),
          gap: 2,
          maxDescLines: 2,
        ),
      ],
    );
    final card = Container(
      width: cardW,
      padding: EdgeInsets.fromLTRB(9 * s, 9 * s, 9 * s, 16 * s),
      decoration: BoxDecoration(
        color: const Color(0xFFF3ECDD),
        borderRadius: BorderRadius.circular(2 * s),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 16 * s,
            offset: Offset(0, 8 * s),
          ),
        ],
      ),
      child: design.textPosition == CardTextPosition.middle
          ? Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    art(width: cardW - 18 * s, height: w * 0.6, radius: 1 * s),
                    SizedBox(height: 10 * s),
                  ],
                ),
                Container(
                  margin: EdgeInsets.symmetric(horizontal: 4 * s),
                  padding: EdgeInsets.symmetric(
                    horizontal: 7 * s,
                    vertical: 6 * s,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xE6F3ECDD),
                    borderRadius: BorderRadius.circular(3 * s),
                    border: Border.all(
                      color: const Color(0x335B4D40),
                      width: 0.8 * s,
                    ),
                  ),
                  child: textBlock,
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: textCross,
              children: [
                if (design.textPosition == CardTextPosition.top) ...[
                  textBlock,
                  SizedBox(height: 10 * s),
                ],
                art(width: cardW - 18 * s, height: w * 0.6, radius: 1 * s),
                if (design.textPosition != CardTextPosition.top) ...[
                  SizedBox(height: 10 * s),
                  textBlock,
                ],
              ],
            ),
    );
    return Container(
      color: rootBackground,
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              left: w * 0.06,
              top: h * 0.06,
              child: Icon(
                Icons.auto_awesome,
                color: secondary.withValues(alpha: 0.6),
                size: 18 * s,
              ),
            ),
            Positioned(
              right: w * 0.08,
              bottom: h * 0.1,
              child: Container(
                width: 34 * s,
                height: 34 * s,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.85),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.favorite_rounded,
                  color: background,
                  size: 15 * s,
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: box.maxWidth,
                  maxHeight: box.maxHeight * 0.92,
                ),
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: Transform.rotate(angle: 0.045, child: card),
                ),
              ),
            ),
            Positioned(
              top: h * 0.11,
              left: w * 0.1,
              right: w * 0.1,
              child: Center(
                child: Transform.rotate(
                  angle: -0.08,
                  child: Container(
                    width: 62 * s,
                    height: 16 * s,
                    color: const Color(0xAAE8DCC0),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _magazine() {
    final compact = h < w;
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(
          title,
          role: _TextRole.title,
          size: 22,
          weight: FontWeight.w700,
          spacing: -0.8,
          maxLines: compact ? 2 : 3,
          height: 1.0,
          family: 'serif',
        ),
        SizedBox(height: 4 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 8.5,
          color: secondary,
          weight: FontWeight.w600,
          maxLines: 2,
        ),
        SizedBox(height: 4 * s),
        metaBlock(
          scale: 0.9,
          categoryColor: Colors.white.withValues(alpha: 0.62),
          genreColor: Colors.white.withValues(alpha: 0.5),
          descColor: Colors.white.withValues(alpha: 0.68),
          gap: 2,
        ),
      ],
    );
    final body = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: textCross,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final factor in [1.0, 0.9, 0.96, 0.7])
                Align(
                  alignment: textAlignAlignment,
                  child: bar(
                    factor * 0.42,
                    heightFactor: 3,
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(width: 10 * s),
        Expanded(
          child: Column(
            crossAxisAlignment: textCross,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final factor in [0.98, 1.0, 0.84, 0.93, 0.5])
                Align(
                  alignment: textAlignAlignment,
                  child: bar(
                    factor * 0.42,
                    heightFactor: 3,
                    color: Colors.white.withValues(alpha: 0.13),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    return Container(
      color: rootBackground,
      padding: EdgeInsets.all(w * (compact ? 0.06 : 0.08)),
      child: Column(
        crossAxisAlignment: textCross,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: txt(
                  'ISSUE 02',
                  role: _TextRole.label,
                  size: 7,
                  spacing: 1.6,
                  color: Colors.white.withValues(alpha: 0.5),
                  maxLines: 1,
                ),
              ),
              txt(
                'THE EDIT',
                role: _TextRole.label,
                size: 7,
                spacing: 1.6,
                color: secondary,
                maxLines: 1,
              ),
            ],
          ),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.25)),
          SizedBox(height: 6 * s),
          Expanded(
            flex: compact ? 2 : 3,
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                fit: StackFit.expand,
                children: [
                  art(radius: 2 * s),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2 * s),
                        gradient: switch (design.textPosition) {
                          CardTextPosition.top => LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              scrimColor.withValues(alpha: 0.78),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.62],
                          ),
                          CardTextPosition.middle => LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              scrimColor.withValues(alpha: 0.76),
                              Colors.transparent,
                            ],
                            stops: const [0.2, 0.5, 0.8],
                          ),
                          CardTextPosition.bottom => LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              scrimColor.withValues(alpha: 0.82),
                            ],
                            stops: const [0.35, 1.0],
                          ),
                        },
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.all(6 * s),
                      child: Align(
                        alignment: textPositionAlignment,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: textPositionAlignment,
                          child: SizedBox(
                            width: box.maxWidth - 12 * s,
                            child: textBlock,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: h * (compact ? 0.02 : 0.03)),
          SizedBox(
            height: h * (compact ? 0.14 : 0.17),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: textPositionAlignment,
              child: SizedBox(width: w * (compact ? 0.88 : 0.84), child: body),
            ),
          ),
        ],
      ),
    );
  }

  Widget _minimal() {
    final compact = h < w;
    return Container(
      decoration: BoxDecoration(
        color: rootBackground,
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      padding: EdgeInsets.all(w * (compact ? 0.08 : 0.11)),
      child: LayoutBuilder(
        builder: (context, box) => Column(
          crossAxisAlignment: textCross,
          children: [
            Row(
              children: [
                Container(
                  width: 7 * s,
                  height: 7 * s,
                  decoration: BoxDecoration(
                    color: primary,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 8 * s),
                Expanded(
                  child: Align(
                    alignment: textAlignAlignment,
                    child: txt(
                      subtitle.isEmpty ? 'SHOWCARD' : subtitle,
                      role: _TextRole.subtitle,
                      size: 7,
                      spacing: 1.4,
                      color: Colors.white.withValues(alpha: 0.4),
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: Align(
                alignment: textPositionAlignment,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: textPositionAlignment,
                  child: SizedBox(
                    width: box.maxWidth,
                    child: Column(
                      crossAxisAlignment: textCross,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        txt(
                          title,
                          role: _TextRole.title,
                          size: 23,
                          weight: FontWeight.w600,
                          height: 1.02,
                          spacing: -0.7,
                          maxLines: compact ? 2 : 3,
                        ),
                        SizedBox(height: h * 0.03),
                        Align(
                          alignment: textAlignAlignment,
                          child: Container(
                            width: 34 * s,
                            height: 1.5 * s,
                            color: primary,
                          ),
                        ),
                        SizedBox(height: h * 0.04),
                        metaBlock(
                          categoryColor: Colors.white.withValues(alpha: 0.55),
                          genreColor: Colors.white.withValues(alpha: 0.42),
                          descColor: Colors.white.withValues(alpha: 0.64),
                          gap: 2.5,
                        ),
                        SizedBox(height: h * 0.04),
                        Container(
                          height: 1,
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                        SizedBox(height: 6 * s),
                        txt(
                          'MADE WITH SHOWCARD',
                          role: _TextRole.label,
                          size: 6,
                          spacing: 1.8,
                          color: Colors.white.withValues(alpha: 0.3),
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quote() {
    final preview = lines
        .where((line) => line.trim().isNotEmpty)
        .take(3)
        .toList();
    final compact = h < w;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [secondary.withValues(alpha: 0.25), rootBackground],
        ),
      ),
      padding: EdgeInsets.all(w * (compact ? 0.07 : 0.11)),
      child: LayoutBuilder(
        builder: (context, box) => Column(
          crossAxisAlignment: textCross,
          children: [
            Align(
              alignment: textAlignAlignment,
              child: Text(
                '“',
                style: TextStyle(
                  color: primary,
                  fontSize: math.min(64 * s, box.maxHeight * 0.26),
                  height: 0.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(
              child: Align(
                alignment: textPositionAlignment,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: textPositionAlignment,
                  child: SizedBox(
                    width: box.maxWidth,
                    child: Column(
                      crossAxisAlignment: textCross,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final line in preview)
                          Padding(
                            padding: EdgeInsets.only(bottom: 6 * s),
                            child: txt(
                              line,
                              size: 15,
                              weight: FontWeight.w600,
                              height: 1.25,
                              maxLines: 3,
                              spacing: -0.2,
                            ),
                          ),
                        SizedBox(height: 4 * s),
                        metaBlock(
                          categoryColor: Colors.white.withValues(alpha: 0.55),
                          genreColor: Colors.white.withValues(alpha: 0.42),
                          descColor: Colors.white.withValues(alpha: 0.64),
                          gap: 2.5,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: h * 0.03),
            Align(
              alignment: textAlignAlignment,
              child: Container(width: 28 * s, height: 1.5 * s, color: primary),
            ),
            SizedBox(height: 8 * s),
            txt(
              title,
              role: _TextRole.title,
              size: 8.5,
              spacing: 1.4,
              color: Colors.white.withValues(alpha: 0.55),
              maxLines: 2,
            ),
            if (subtitle.trim().isNotEmpty) ...[
              SizedBox(height: 3 * s),
              txt(
                subtitle,
                role: _TextRole.subtitle,
                size: 7,
                weight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.42),
                maxLines: 1,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _vintage() {
    final compact = h < w;
    return Container(
      color: rootBackground,
      padding: EdgeInsets.all(w * (compact ? 0.045 : 0.06)),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: primary.withValues(alpha: 0.55),
            width: 2 * s,
          ),
        ),
        padding: EdgeInsets.all(w * (compact ? 0.03 : 0.04)),
        child: LayoutBuilder(
          builder: (context, box) => Column(
            children: [
              Container(height: 1 * s, color: primary.withValues(alpha: 0.5)),
              SizedBox(height: h * (compact ? 0.015 : 0.025)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: txt(
                      'EST. 2026',
                      role: _TextRole.label,
                      size: 6.5,
                      spacing: 1.8,
                      color: primary.withValues(alpha: 0.85),
                      maxLines: 1,
                    ),
                  ),
                  SizedBox(width: 4 * s),
                  Icon(
                    Icons.auto_awesome,
                    size: 9 * s,
                    color: primary.withValues(alpha: 0.8),
                  ),
                  SizedBox(width: 4 * s),
                  Flexible(
                    child: txt(
                      'NO. 01',
                      role: _TextRole.label,
                      size: 6.5,
                      spacing: 1.8,
                      color: primary.withValues(alpha: 0.85),
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
              SizedBox(height: h * (compact ? 0.02 : 0.035)),
              Expanded(
                flex: compact ? 2 : 3,
                child: Container(
                  padding: EdgeInsets.all(5 * s),
                  decoration: BoxDecoration(
                    color: const Color(0xFF231B12),
                    border: Border.all(color: primary.withValues(alpha: 0.4)),
                  ),
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Color(0x66C09A5B),
                      BlendMode.modulate,
                    ),
                    child: art(width: double.infinity),
                  ),
                ),
              ),
              SizedBox(height: h * (compact ? 0.02 : 0.04)),
              Flexible(
                flex: compact ? 3 : 2,
                child: Align(
                  alignment: textPositionAlignment,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: textPositionAlignment,
                    child: SizedBox(
                      width: box.maxWidth,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: textCross,
                        children: [
                          txt(
                            title,
                            role: _TextRole.title,
                            size: 17,
                            weight: FontWeight.w600,
                            family: 'serif',
                            color: primary,
                            maxLines: 2,
                            height: 1.05,
                          ),
                          SizedBox(height: 5 * s),
                          Align(
                            alignment: textAlignAlignment,
                            child: Container(
                              width: 22 * s,
                              height: 1 * s,
                              color: primary.withValues(alpha: 0.6),
                            ),
                          ),
                          SizedBox(height: 5 * s),
                          txt(
                            subtitle,
                            role: _TextRole.subtitle,
                            size: 8,
                            weight: FontWeight.w500,
                            color: primary.withValues(alpha: 0.7),
                            family: 'serif',
                            maxLines: 1,
                          ),
                          SizedBox(height: 4 * s),
                          metaBlock(
                            scale: 0.85,
                            categoryColor: primary.withValues(alpha: 0.78),
                            genreColor: primary.withValues(alpha: 0.6),
                            descColor: primary.withValues(alpha: 0.72),
                            lineColor: primary.withValues(alpha: 0.4),
                            gap: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: h * (compact ? 0.015 : 0.025)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _retro() {
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(
          title,
          role: _TextRole.title,
          size: 21,
          weight: FontWeight.w900,
          spacing: 1.2,
          maxLines: 2,
          color: primary,
          shadows: [Shadow(color: secondary, blurRadius: 12 * s)],
        ),
        SizedBox(height: 4 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 8,
          spacing: 1.6,
          color: secondary,
          maxLines: 2,
        ),
        SizedBox(height: 5 * s),
        metaBlock(
          scale: 0.9,
          categoryColor: Colors.white.withValues(alpha: 0.68),
          genreColor: Colors.white.withValues(alpha: 0.54),
          descColor: Colors.white.withValues(alpha: 0.7),
          gap: 2.5,
        ),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF1B0B2E), rootBackground],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: h * 0.1,
            left: w * 0.1,
            right: w * 0.1,
            height: h * 0.38,
            child: ClipOval(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [primary, secondary],
                  ),
                ),
                child: Align(
                  alignment: const Alignment(0, 0.4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      5,
                      (i) => Container(
                        height: (4 + i * 3) * s,
                        color: scrimColor.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: h * 0.5,
            left: 0,
            right: 0,
            bottom: h * 0.22,
            child: CustomPaint(
              painter: _GridPainter(color: secondary.withValues(alpha: 0.5)),
            ),
          ),
          overlayText(
            textBlock,
            padding: EdgeInsets.fromLTRB(
              w * 0.08,
              h * 0.055,
              w * 0.08,
              h * 0.05,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cinematic() {
    final textBlock = Column(
      crossAxisAlignment: textCross,
      mainAxisSize: MainAxisSize.min,
      children: [
        txt(
          title,
          role: _TextRole.title,
          size: 17,
          weight: FontWeight.w600,
          spacing: 1.2,
          maxLines: 2,
          height: 1.15,
        ),
        SizedBox(height: 6 * s),
        txt(
          subtitle,
          role: _TextRole.subtitle,
          size: 7.5,
          spacing: 2,
          color: primary,
          maxLines: 2,
        ),
        SizedBox(height: 5 * s),
        metaBlock(
          categoryColor: Colors.white.withValues(alpha: 0.62),
          genreColor: Colors.white.withValues(alpha: 0.5),
          descColor: Colors.white.withValues(alpha: 0.7),
          gap: 2.5,
        ),
      ],
    );
    return Container(
      color: rootBackground,
      child: Column(
        children: [
          Container(height: h * 0.14, color: Colors.black),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                art(width: w, height: h, fit: BoxFit.cover),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.4),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.8),
                      ],
                    ),
                  ),
                ),
                overlayText(
                  textBlock,
                  padding: EdgeInsets.symmetric(
                    horizontal: w * 0.1,
                    vertical: h * 0.04,
                  ),
                ),
              ],
            ),
          ),
          Container(height: h * 0.14, color: Colors.black),
        ],
      ),
    );
  }
}

enum _TextRole { auto, title, subtitle, category, genres, description, label }

class _CompactDisc extends StatelessWidget {
  const _CompactDisc({
    required this.size,
    required this.ls,
    required this.primary,
    required this.secondary,
    required this.holeColor,
    this.imageUrl,
  });

  final double size;
  final double ls;
  final Color primary;
  final Color secondary;
  final Color holeColor;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(
          colors: [
            const Color(0xFFD7DDE8),
            primary.withValues(alpha: 0.85),
            const Color(0xFFF6F8FC),
            secondary.withValues(alpha: 0.85),
            const Color(0xFFB9C2D0),
            primary.withValues(alpha: 0.7),
            const Color(0xFFD7DDE8),
          ],
          stops: const [0.0, 0.16, 0.34, 0.52, 0.68, 0.84, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 14 * ls,
            offset: Offset(4 * ls, 8 * ls),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (imageUrl != null && imageUrl!.isNotEmpty)
            Positioned.fill(
              child: ClipOval(
                child: Artwork(
                  url: imageUrl,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  fadeIn: false,
                ),
              ),
            ),
          Positioned.fill(
            child: CustomPaint(painter: _DiscRingsPainter(stroke: 0.7 * ls)),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.45),
                  width: 1.2 * ls,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.38),
                    Colors.white.withValues(alpha: 0.0),
                    Colors.white.withValues(alpha: 0.12),
                  ],
                  stops: const [0.0, 0.35, 0.55],
                ),
              ),
            ),
          ),
          if (imageUrl != null && imageUrl!.isNotEmpty)
            Container(
              width: size * 0.2,
              height: size * 0.2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.35),
                  width: 1 * ls,
                ),
              ),
              child: Center(
                child: Container(
                  width: size * 0.14,
                  height: size * 0.14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: holeColor,
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.3),
                      width: 1 * ls,
                    ),
                  ),
                ),
              ),
            )
          else
            Container(
              width: size * 0.42,
              height: size * 0.42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [primary, secondary],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.45),
                  width: 1 * ls,
                ),
              ),
              child: Center(
                child: Container(
                  width: size * 0.15,
                  height: size * 0.15,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: holeColor,
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.3),
                      width: 1 * ls,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DiscRingsPainter extends CustomPainter {
  const _DiscRingsPainter({required this.stroke});
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = Colors.white.withValues(alpha: 0.16);
    for (final factor in const [0.94, 0.86, 0.78, 0.7, 0.46]) {
      canvas.drawCircle(center, radius * factor, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DiscRingsPainter oldDelegate) =>
      oldDelegate.stroke != stroke;
}

class _VinylDisc extends StatelessWidget {
  const _VinylDisc({
    required this.size,
    required this.s,
    required this.primary,
    required this.secondary,
    this.recordColor,
    this.labelColor,
    this.labelImageUrl,
  });

  final double size;
  final double s;
  final Color primary;
  final Color secondary;
  final Color? recordColor;
  final Color? labelColor;
  final String? labelImageUrl;

  @override
  Widget build(BuildContext context) {
    final body = recordColor ?? const Color(0xFF17171A);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Color.lerp(body, Colors.white, 0.08) ?? body,
            body,
            Color.lerp(body, Colors.black, 0.55) ?? body,
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 16 * s,
            offset: Offset(4 * s, 8 * s),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _VinylGroovesPainter(stroke: 0.8 * s)),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.0),
                    Colors.white.withValues(alpha: 0.12),
                    Colors.white.withValues(alpha: 0.0),
                    Colors.white.withValues(alpha: 0.0),
                    Colors.white.withValues(alpha: 0.07),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.08, 0.18, 0.5, 0.6, 0.72],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.1),
                  width: 1.4 * s,
                ),
              ),
            ),
          ),
          Container(
            width: size * 0.34,
            height: size * 0.34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  labelColor ?? primary,
                  Color.lerp(labelColor ?? secondary, Colors.black, 0.25) ??
                      secondary,
                ],
              ),
              border: Border.all(
                color: Colors.black.withValues(alpha: 0.35),
                width: 1 * s,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 4 * s,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (labelImageUrl != null && labelImageUrl!.isNotEmpty)
                  ClipOval(
                    child: Artwork(
                      url: labelImageUrl,
                      width: size * 0.34,
                      height: size * 0.34,
                      fit: BoxFit.cover,
                      fadeIn: false,
                    ),
                  ),
                Container(
                  width: size * 0.26,
                  height: size * 0.26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.22),
                      width: 0.7 * s,
                    ),
                  ),
                ),
                Container(
                  width: size * 0.085,
                  height: size * 0.085,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF08080A),
                  ),
                ),
                Positioned(
                  top: size * 0.055,
                  child: Container(
                    width: size * 0.06,
                    height: 1.4 * s,
                    color: Colors.black.withValues(alpha: 0.45),
                  ),
                ),
                Positioned(
                  top: size * 0.052,
                  right: size * 0.032,
                  child: Container(
                    width: size * 0.032,
                    height: size * 0.032,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VinylGroovesPainter extends CustomPainter {
  _VinylGroovesPainter({required this.stroke});
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2 - stroke;
    final minRadius = size.width * 0.19;
    const rings = 30;
    for (var i = 0; i < rings; i++) {
      final t = i / (rings - 1);
      final radius = minRadius + (maxRadius - minRadius) * t;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = i % 5 == 0 ? stroke * 1.5 : stroke * 0.7
        ..color = i % 5 == 0
            ? Colors.white.withValues(alpha: 0.1)
            : Colors.white.withValues(alpha: 0.045);
      canvas.drawCircle(center, radius, paint);
    }
    canvas.drawCircle(
      center,
      maxRadius * 0.9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 2.2
        ..color = Colors.black.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _VinylGroovesPainter oldDelegate) =>
      oldDelegate.stroke != stroke;
}

class _PerforationPainter extends CustomPainter {
  _PerforationPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const dash = 4.0;
    const gap = 4.0;
    for (var y = 0.0; y < size.height; y += dash + gap) {
      canvas.drawRect(Rect.fromLTWH(size.width / 2 - 1, y, 2, dash), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PerforationPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _GridPainter extends CustomPainter {
  _GridPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final horizon = size.height * 0.15;
    for (var i = 0; i <= 8; i++) {
      final t = i / 8;
      final y = horizon + (size.height - horizon) * t * t;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    for (var i = -4; i <= 4; i++) {
      canvas.drawLine(
        Offset(size.width / 2 + i * 8, horizon),
        Offset(size.width / 2 + i * size.width * 0.16, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CassetteReelPainter extends CustomPainter {
  _CassetteReelPainter({required this.tapeColor, required this.hubColor});

  final Color tapeColor;
  final Color hubColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFF0C0B0A));
    canvas.drawCircle(
      center,
      r * 0.86,
      Paint()
        ..shader = RadialGradient(
          colors: [tapeColor, Color.lerp(tapeColor, Colors.black, 0.55)!],
        ).createShader(Rect.fromCircle(center: center, radius: r * 0.86)),
    );
    canvas.drawCircle(
      center,
      r * 0.86,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, r * 0.04)
        ..color = Colors.black.withValues(alpha: 0.35),
    );
    canvas.drawCircle(center, r * 0.38, Paint()..color = hubColor);
    canvas.drawCircle(
      center,
      r * 0.38,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, r * 0.04)
        ..color = Colors.black.withValues(alpha: 0.45),
    );
    final toothPaint = Paint()..color = const Color(0xFF17130F);
    for (var i = 0; i < 6; i++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(i * math.pi / 3);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(r * 0.22, 0),
            width: r * 0.13,
            height: r * 0.15,
          ),
          Radius.circular(r * 0.04),
        ),
        toothPaint,
      );
      canvas.restore();
    }
    canvas.drawCircle(
      center,
      r * 0.14,
      Paint()..color = const Color(0xFF0A0909),
    );
    canvas.drawCircle(
      center,
      r * 0.96,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, r * 0.035)
        ..color = Colors.white.withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(covariant _CassetteReelPainter oldDelegate) =>
      oldDelegate.tapeColor != tapeColor || oldDelegate.hubColor != hubColor;
}

class _CassetteHeadPainter extends CustomPainter {
  _CassetteHeadPainter({required this.color, required this.highlight});

  final Color color;
  final Color highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final housing = Path()
      ..moveTo(w * 0.16, 0)
      ..lineTo(w * 0.84, 0)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(housing, Paint()..color = color);

    final holeR = h * 0.26;
    final holePaint = Paint()..color = color;
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.7, h * 0.06)
      ..color = highlight;
    for (final x in [w * 0.30, w * 0.70]) {
      final center = Offset(x, h * 0.56);
      canvas.drawCircle(center, holeR, holePaint);
      canvas.drawCircle(center, holeR, rimPaint);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.62),
          width: w * 0.16,
          height: h * 0.34,
        ),
        Radius.circular(h * 0.08),
      ),
      Paint()..color = Color.lerp(color, Colors.white, 0.08)!,
    );
  }

  @override
  bool shouldRepaint(covariant _CassetteHeadPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.highlight != highlight;
}
