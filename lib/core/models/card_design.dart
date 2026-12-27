import 'project.dart';

enum CardFontChoice {
  template,
  sans,
  serif,
  mono;

  static CardFontChoice fromName(String? value) =>
      CardFontChoice.values.firstWhere(
        (f) => f.name == value,
        orElse: () => CardFontChoice.template,
      );
}

enum CardTextCase {
  none,
  upper,
  lower;

  static CardTextCase fromName(String? value) => CardTextCase.values.firstWhere(
    (c) => c.name == value,
    orElse: () => CardTextCase.none,
  );
}

enum CardBackgroundType {
  template,
  blur,
  solid,
  gradient;

  static CardBackgroundType fromName(String? value) =>
      CardBackgroundType.values.firstWhere(
        (b) => b.name == value,
        orElse: () => CardBackgroundType.template,
      );
}

enum CardTextPosition {
  top,
  middle,
  bottom;

  static CardTextPosition fromName(String? value) =>
      CardTextPosition.values.firstWhere(
        (p) => p.name == value,
        orElse: () => CardTextPosition.bottom,
      );
}

enum CardTextAlign {
  left,
  center,
  right;

  static CardTextAlign fromName(String? value) => CardTextAlign.values
      .firstWhere((a) => a.name == value, orElse: () => CardTextAlign.left);
}

class CardDesign {
  const CardDesign({
    this.title,
    this.subtitle,
    this.overview,
    this.lyrics,
    this.syncedLyrics,
    this.liveSyncedLyrics,
    this.artworkUrl,
    this.primaryColor,
    this.secondaryColor,
    this.backgroundColor,
    this.textColor,
    this.useGradientText = false,
    this.gradientStart = defaultGradientStart,
    this.gradientEnd = defaultGradientEnd,
    this.font = CardFontChoice.template,
    this.textScale = 1.0,
    this.letterSpacing = 0.0,
    this.textCase = CardTextCase.none,
    this.aspectRatio,
    this.cornerRadius,
    this.artworkZoom = 1.0,
    this.backgroundType = CardBackgroundType.template,
    this.backgroundBlur = 30.0,
    this.backgroundZoom = 1.5,
    this.backgroundOpacity = 0.7,
    this.solidColor = 0xFF121212,
    this.bgGradientStart = 0xFF000000,
    this.bgGradientEnd = 0xFF2C2C2C,
    this.titleSize = 32.0,
    this.subtitleSize = 14.0,
    this.categorySize = 10.0,
    this.genresSize = 10.0,
    this.descSize = 12.0,
    this.textPosition = CardTextPosition.bottom,
    this.textAlign = CardTextAlign.left,
    this.showDescription = false,
    this.showCategoryLine = true,
    this.frameHeight = 350.0,
    this.posterScale = 1.0,
    this.posterX = 0.0,
    this.posterY = 0.0,
    this.posterCorner = 24.0,
    this.windowCorner = 30.0,
    this.applyFontToAll = false,
    this.vinylSpin = true,
    this.vinylTonearm = true,
    this.cdShowDisc = true,
    this.cdShowSpine = true,
    this.cdSpin = true,
    this.vinylRecordColor,
    this.vinylLabelColor,
    this.vinylLabelImageUrl,
    this.cdDiscImageUrl,
  });

  static const defaultGradientStart = 0xFFE11D48;
  static const defaultGradientEnd = 0xFF0EA5E9;
  static const defaultVinylRecordColor = 0xFF17171A;
  static const defaultVinylLabelColor = 0xFFE8D6A8;
  static const minTextScale = 0.6;
  static const maxTextScale = 1.8;
  static const minLetterSpacing = -2.0;
  static const maxLetterSpacing = 10.0;
  static const minAspectRatio = 0.5;
  static const maxAspectRatio = 2.0;
  static const minCornerRadius = 0.0;
  static const maxCornerRadius = 48.0;
  static const minArtworkZoom = 1.0;
  static const maxArtworkZoom = 2.5;

  final String? title;
  final String? subtitle;
  final String? overview;
  final String? lyrics;

  final String? syncedLyrics;

  final String? liveSyncedLyrics;
  final String? artworkUrl;
  final int? primaryColor;
  final int? secondaryColor;
  final int? backgroundColor;
  final int? textColor;
  final bool useGradientText;
  final int gradientStart;
  final int gradientEnd;
  final CardFontChoice font;
  final double textScale;
  final double letterSpacing;
  final CardTextCase textCase;
  final double? aspectRatio;
  final double? cornerRadius;
  final double artworkZoom;

  final CardBackgroundType backgroundType;
  final double backgroundBlur;
  final double backgroundZoom;
  final double backgroundOpacity;
  final int solidColor;
  final int bgGradientStart;
  final int bgGradientEnd;
  final double titleSize;
  final double subtitleSize;
  final double categorySize;
  final double genresSize;
  final double descSize;
  final CardTextPosition textPosition;
  final CardTextAlign textAlign;
  final bool showDescription;
  final bool showCategoryLine;
  final double frameHeight;
  final double posterScale;
  final double posterX;
  final double posterY;
  final double posterCorner;
  final double windowCorner;
  final bool applyFontToAll;

  final bool vinylSpin;

  final bool vinylTonearm;

  final bool cdShowDisc;

  final bool cdShowSpine;

  final bool cdSpin;

  final int? vinylRecordColor;

  final int? vinylLabelColor;

  final String? vinylLabelImageUrl;

  final String? cdDiscImageUrl;

  CardDesign copyWith({
    String? title,
    String? subtitle,
    String? overview,
    String? lyrics,
    String? syncedLyrics,
    bool clearSyncedLyrics = false,
    String? liveSyncedLyrics,
    bool clearLiveSyncedLyrics = false,
    String? artworkUrl,
    int? primaryColor,
    int? secondaryColor,
    int? backgroundColor,
    int? textColor,
    bool? useGradientText,
    int? gradientStart,
    int? gradientEnd,
    CardFontChoice? font,
    double? textScale,
    double? letterSpacing,
    CardTextCase? textCase,
    double? aspectRatio,
    bool clearAspectRatio = false,
    double? cornerRadius,
    bool clearCornerRadius = false,
    double? artworkZoom,
    CardBackgroundType? backgroundType,
    double? backgroundBlur,
    double? backgroundZoom,
    double? backgroundOpacity,
    int? solidColor,
    int? bgGradientStart,
    int? bgGradientEnd,
    double? titleSize,
    double? subtitleSize,
    double? categorySize,
    double? genresSize,
    double? descSize,
    CardTextPosition? textPosition,
    CardTextAlign? textAlign,
    bool? showDescription,
    bool? showCategoryLine,
    double? frameHeight,
    double? posterScale,
    double? posterX,
    double? posterY,
    double? posterCorner,
    double? windowCorner,
    bool? applyFontToAll,
    bool? vinylSpin,
    bool? vinylTonearm,
    bool? cdShowDisc,
    bool? cdShowSpine,
    bool? cdSpin,
    int? vinylRecordColor,
    bool clearVinylRecordColor = false,
    int? vinylLabelColor,
    bool clearVinylLabelColor = false,
    String? vinylLabelImageUrl,
    bool clearVinylLabelImageUrl = false,
    String? cdDiscImageUrl,
    bool clearCdDiscImageUrl = false,
  }) => CardDesign(
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    overview: overview ?? this.overview,
    lyrics: lyrics ?? this.lyrics,
    syncedLyrics: clearSyncedLyrics
        ? null
        : (syncedLyrics ?? this.syncedLyrics),
    liveSyncedLyrics: clearLiveSyncedLyrics
        ? null
        : (liveSyncedLyrics ?? this.liveSyncedLyrics),
    artworkUrl: artworkUrl ?? this.artworkUrl,
    primaryColor: primaryColor ?? this.primaryColor,
    secondaryColor: secondaryColor ?? this.secondaryColor,
    backgroundColor: backgroundColor ?? this.backgroundColor,
    textColor: textColor ?? this.textColor,
    useGradientText: useGradientText ?? this.useGradientText,
    gradientStart: gradientStart ?? this.gradientStart,
    gradientEnd: gradientEnd ?? this.gradientEnd,
    font: font ?? this.font,
    textScale: textScale ?? this.textScale,
    letterSpacing: letterSpacing ?? this.letterSpacing,
    textCase: textCase ?? this.textCase,
    aspectRatio: clearAspectRatio ? null : (aspectRatio ?? this.aspectRatio),
    cornerRadius: clearCornerRadius
        ? null
        : (cornerRadius ?? this.cornerRadius),
    artworkZoom: artworkZoom ?? this.artworkZoom,
    backgroundType: backgroundType ?? this.backgroundType,
    backgroundBlur: backgroundBlur ?? this.backgroundBlur,
    backgroundZoom: backgroundZoom ?? this.backgroundZoom,
    backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
    solidColor: solidColor ?? this.solidColor,
    bgGradientStart: bgGradientStart ?? this.bgGradientStart,
    bgGradientEnd: bgGradientEnd ?? this.bgGradientEnd,
    titleSize: titleSize ?? this.titleSize,
    subtitleSize: subtitleSize ?? this.subtitleSize,
    categorySize: categorySize ?? this.categorySize,
    genresSize: genresSize ?? this.genresSize,
    descSize: descSize ?? this.descSize,
    textPosition: textPosition ?? this.textPosition,
    textAlign: textAlign ?? this.textAlign,
    showDescription: showDescription ?? this.showDescription,
    showCategoryLine: showCategoryLine ?? this.showCategoryLine,
    frameHeight: frameHeight ?? this.frameHeight,
    posterScale: posterScale ?? this.posterScale,
    posterX: posterX ?? this.posterX,
    posterY: posterY ?? this.posterY,
    posterCorner: posterCorner ?? this.posterCorner,
    windowCorner: windowCorner ?? this.windowCorner,
    applyFontToAll: applyFontToAll ?? this.applyFontToAll,
    vinylSpin: vinylSpin ?? this.vinylSpin,
    vinylTonearm: vinylTonearm ?? this.vinylTonearm,
    cdShowDisc: cdShowDisc ?? this.cdShowDisc,
    cdShowSpine: cdShowSpine ?? this.cdShowSpine,
    cdSpin: cdSpin ?? this.cdSpin,
    vinylRecordColor: clearVinylRecordColor
        ? null
        : (vinylRecordColor ?? this.vinylRecordColor),
    vinylLabelColor: clearVinylLabelColor
        ? null
        : (vinylLabelColor ?? this.vinylLabelColor),
    vinylLabelImageUrl: clearVinylLabelImageUrl
        ? null
        : (vinylLabelImageUrl ?? this.vinylLabelImageUrl),
    cdDiscImageUrl: clearCdDiscImageUrl
        ? null
        : (cdDiscImageUrl ?? this.cdDiscImageUrl),
  );

  Map<String, dynamic> toJson() => {
    if (title != null && title!.isNotEmpty) 'title': title,
    if (subtitle != null && subtitle!.isNotEmpty) 'subtitle': subtitle,
    if (overview != null && overview!.isNotEmpty) 'overview': overview,
    if (lyrics != null && lyrics!.isNotEmpty) 'lyrics': lyrics,
    if (syncedLyrics != null && syncedLyrics!.isNotEmpty)
      'syncedLyrics': syncedLyrics,
    if (liveSyncedLyrics != null && liveSyncedLyrics!.isNotEmpty)
      'liveSyncedLyrics': liveSyncedLyrics,
    if (artworkUrl != null && artworkUrl!.isNotEmpty) 'artworkUrl': artworkUrl,
    if (primaryColor != null) 'primaryColor': primaryColor,
    if (secondaryColor != null) 'secondaryColor': secondaryColor,
    if (backgroundColor != null) 'backgroundColor': backgroundColor,
    if (textColor != null) 'textColor': textColor,
    'useGradientText': useGradientText,
    'gradientStart': gradientStart,
    'gradientEnd': gradientEnd,
    'font': font.name,
    'textScale': textScale,
    'letterSpacing': letterSpacing,
    'textCase': textCase.name,
    if (aspectRatio != null) 'aspectRatio': aspectRatio,
    if (cornerRadius != null) 'cornerRadius': cornerRadius,
    'artworkZoom': artworkZoom,
    'backgroundType': backgroundType.name,
    'backgroundBlur': backgroundBlur,
    'backgroundZoom': backgroundZoom,
    'backgroundOpacity': backgroundOpacity,
    'solidColor': solidColor,
    'bgGradientStart': bgGradientStart,
    'bgGradientEnd': bgGradientEnd,
    'titleSize': titleSize,
    'subtitleSize': subtitleSize,
    'categorySize': categorySize,
    'genresSize': genresSize,
    'descSize': descSize,
    'textPosition': textPosition.name,
    'textAlign': textAlign.name,
    'showDescription': showDescription,
    'showCategoryLine': showCategoryLine,
    'frameHeight': frameHeight,
    'posterScale': posterScale,
    'posterX': posterX,
    'posterY': posterY,
    'posterCorner': posterCorner,
    'windowCorner': windowCorner,
    'applyFontToAll': applyFontToAll,
    'vinylSpin': vinylSpin,
    'vinylTonearm': vinylTonearm,
    'cdShowDisc': cdShowDisc,
    'cdShowSpine': cdShowSpine,
    'cdSpin': cdSpin,
    if (vinylRecordColor != null) 'vinylRecordColor': vinylRecordColor,
    if (vinylLabelColor != null) 'vinylLabelColor': vinylLabelColor,
    if (vinylLabelImageUrl != null && vinylLabelImageUrl!.isNotEmpty)
      'vinylLabelImageUrl': vinylLabelImageUrl,
    if (cdDiscImageUrl != null && cdDiscImageUrl!.isNotEmpty)
      'cdDiscImageUrl': cdDiscImageUrl,
  };

  factory CardDesign.fromJson(Map<String, dynamic> json) => CardDesign(
    title: _text(json['title']),
    subtitle: _text(json['subtitle']),
    overview: _text(json['overview']),
    lyrics: _text(json['lyrics']),
    syncedLyrics: _text(json['syncedLyrics']),
    liveSyncedLyrics: _text(json['liveSyncedLyrics']),
    artworkUrl: _text(json['artworkUrl']),
    primaryColor: _color(json['primaryColor']),
    secondaryColor: _color(json['secondaryColor']),
    backgroundColor: _color(json['backgroundColor']),
    textColor: _color(json['textColor']),
    useGradientText: json['useGradientText'] is bool
        ? json['useGradientText'] as bool
        : false,
    gradientStart: _color(json['gradientStart']) ?? defaultGradientStart,
    gradientEnd: _color(json['gradientEnd']) ?? defaultGradientEnd,
    font: CardFontChoice.fromName(
      json['font'] is String ? json['font'] as String : null,
    ),
    textScale: _range(json['textScale'], 1.0, minTextScale, maxTextScale),
    letterSpacing: _range(
      json['letterSpacing'],
      0.0,
      minLetterSpacing,
      maxLetterSpacing,
    ),
    textCase: CardTextCase.fromName(
      json['textCase'] is String ? json['textCase'] as String : null,
    ),
    aspectRatio: json['aspectRatio'] is num
        ? _range(json['aspectRatio'], 0.8, minAspectRatio, maxAspectRatio)
        : null,
    cornerRadius: json['cornerRadius'] is num
        ? _range(json['cornerRadius'], 16.0, minCornerRadius, maxCornerRadius)
        : null,
    artworkZoom: _range(
      json['artworkZoom'],
      1.0,
      minArtworkZoom,
      maxArtworkZoom,
    ),
    backgroundType: CardBackgroundType.fromName(
      json['backgroundType'] is String
          ? json['backgroundType'] as String
          : null,
    ),
    backgroundBlur: _range(json['backgroundBlur'], 30.0, 0.0, 60.0),
    backgroundZoom: _range(json['backgroundZoom'], 1.5, 1.0, 2.5),
    backgroundOpacity: _range(json['backgroundOpacity'], 0.7, 0.0, 1.0),
    solidColor: _color(json['solidColor']) ?? 0xFF121212,
    bgGradientStart: _color(json['bgGradientStart']) ?? 0xFF000000,
    bgGradientEnd: _color(json['bgGradientEnd']) ?? 0xFF2C2C2C,
    titleSize: _range(json['titleSize'], 32.0, 12.0, 72.0),
    subtitleSize: _range(json['subtitleSize'], 14.0, 8.0, 40.0),
    categorySize: _range(json['categorySize'], 10.0, 6.0, 24.0),
    genresSize: _range(json['genresSize'], 10.0, 6.0, 24.0),
    descSize: _range(json['descSize'], 12.0, 8.0, 28.0),
    textPosition: CardTextPosition.fromName(
      json['textPosition'] is String ? json['textPosition'] as String : null,
    ),
    textAlign: CardTextAlign.fromName(
      json['textAlign'] is String ? json['textAlign'] as String : null,
    ),
    showDescription: json['showDescription'] is bool
        ? json['showDescription'] as bool
        : false,
    showCategoryLine: json['showCategoryLine'] is bool
        ? json['showCategoryLine'] as bool
        : true,
    frameHeight: _range(json['frameHeight'], 350.0, 140.0, 520.0),
    posterScale: _range(json['posterScale'], 1.0, 0.8, 2.5),
    posterX: _range(json['posterX'], 0.0, -150.0, 150.0),
    posterY: _range(json['posterY'], 0.0, -150.0, 150.0),
    posterCorner: _range(json['posterCorner'], 24.0, 0.0, 80.0),
    windowCorner: _range(json['windowCorner'], 30.0, 0.0, 80.0),
    applyFontToAll: json['applyFontToAll'] is bool
        ? json['applyFontToAll'] as bool
        : false,
    vinylSpin: json['vinylSpin'] is bool ? json['vinylSpin'] as bool : true,
    vinylTonearm: json['vinylTonearm'] is bool
        ? json['vinylTonearm'] as bool
        : true,
    cdShowDisc: json['cdShowDisc'] is bool ? json['cdShowDisc'] as bool : true,
    cdShowSpine: json['cdShowSpine'] is bool
        ? json['cdShowSpine'] as bool
        : true,
    cdSpin: json['cdSpin'] is bool ? json['cdSpin'] as bool : true,
    vinylRecordColor: _color(json['vinylRecordColor']),
    vinylLabelColor: _color(json['vinylLabelColor']),
    vinylLabelImageUrl: _text(json['vinylLabelImageUrl']),
    cdDiscImageUrl: _text(json['cdDiscImageUrl']),
  );

  static String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : value;
  }

  static int? _color(Object? value) {
    if (value is! int || value < 0 || value > 0xFFFFFFFF) return null;
    return value;
  }

  static double _range(Object? value, double fallback, double min, double max) {
    if (value is! num || value.isNaN) return fallback;
    return value.toDouble().clamp(min, max);
  }
}

CardDesign readCardDesign(ProjectDocument document) {
  final raw = document.canvas['design'];
  if (raw is Map) {
    try {
      return CardDesign.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return const CardDesign();
    }
  }
  return const CardDesign();
}
