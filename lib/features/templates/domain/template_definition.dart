import 'dart:convert';

import '../../../core/models/media_item.dart';

enum TemplateFamily {
  music,
  movies,
  games,
  universal;

  static TemplateFamily fromName(String? value) =>
      TemplateFamily.values.firstWhere(
        (f) => f.name == value,
        orElse: () => TemplateFamily.universal,
      );

  String get label => switch (this) {
    TemplateFamily.music => 'Music',
    TemplateFamily.movies => 'Movies & Series',
    TemplateFamily.games => 'Games',
    TemplateFamily.universal => 'Universal',
  };

  MediaCategory get correspondingCategory => switch (this) {
    TemplateFamily.music => MediaCategory.music,
    TemplateFamily.movies => MediaCategory.moviesAndSeries,
    TemplateFamily.games => MediaCategory.games,
    TemplateFamily.universal => MediaCategory.blankStudio,
  };

  static TemplateFamily forCategory(MediaCategory category) =>
      switch (category) {
        MediaCategory.music => TemplateFamily.music,
        MediaCategory.moviesAndSeries => TemplateFamily.movies,
        MediaCategory.games => TemplateFamily.games,
        MediaCategory.blankStudio => TemplateFamily.universal,
      };
}

enum TemplateLayout {
  vinylExperience,
  cdJewelCase,
  cassette,
  musicPlayer,
  lyricsCard,
  audioVisualizer,
  recordCollector,
  cinematicPoster,
  filmRoll,
  movieTicket,
  editorialReview,
  minimalFilmCard,
  gameCollectible,
  holoTradingCard,
  gameCover,
  achievementCard,
  classicCard,
  moodboard,
  scrapbook,
  editorialMagazine,
  minimal,
  quoteCard,
  vintage,
  retro,
  cinematic;

  static TemplateLayout? tryParse(String? value) {
    for (final layout in TemplateLayout.values) {
      if (layout.name == value) return layout;
    }
    return null;
  }
}

class TemplateDefinition {
  const TemplateDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.family,
    required this.layout,
    required this.primaryColor,
    required this.secondaryColor,
    required this.backgroundColor,
    this.tags = const [],
    this.aspectRatio = 4 / 5,
    this.animated = false,
  });

  final String id;
  final String name;
  final String description;
  final TemplateFamily family;
  final TemplateLayout layout;
  final int primaryColor;
  final int secondaryColor;
  final int backgroundColor;
  final List<String> tags;
  final double aspectRatio;
  final bool animated;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'family': family.name,
    'layout': layout.name,
    'primaryColor': primaryColor,
    'secondaryColor': secondaryColor,
    'backgroundColor': backgroundColor,
    'tags': tags,
    'aspectRatio': aspectRatio,
    'animated': animated,
  };
}

class TemplateSchemaException implements Exception {
  const TemplateSchemaException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract final class TemplateSchema {
  static const formatId = 'showcard.template';
  static const currentVersion = 1;
  static const maxStringLength = 240;
  static const maxTags = 12;

  static Map<String, dynamic> exportEnvelope(TemplateDefinition template) => {
    'format': formatId,
    'version': currentVersion,
    'template': template.toJson(),
  };

  static String encode(TemplateDefinition template) =>
      const JsonEncoder.withIndent('  ').convert(exportEnvelope(template));

  static TemplateDefinition decode(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw const TemplateSchemaException('The file is not valid JSON.');
    }
    if (decoded is! Map) {
      throw const TemplateSchemaException(
        'The template file must contain an object.',
      );
    }
    final envelope = Map<String, dynamic>.from(decoded);
    if (envelope['format'] != formatId) {
      throw const TemplateSchemaException(
        'This is not a Showcard template file.',
      );
    }
    final version = envelope['version'];
    if (version is! int) {
      throw const TemplateSchemaException('The template file has no version.');
    }
    if (version > currentVersion) {
      throw const TemplateSchemaException(
        'This template was made for a newer Showcard version.',
      );
    }
    final templateJson = envelope['template'];
    if (templateJson is! Map) {
      throw const TemplateSchemaException(
        'The template file has no template definition.',
      );
    }
    return fromJson(Map<String, dynamic>.from(templateJson));
  }

  static TemplateDefinition fromJson(Map<String, dynamic> json) {
    final id = _string(
      json,
      'id',
      maxLength: 64,
      pattern: RegExp(r'^[a-z0-9][a-z0-9_-]*$'),
    );
    final name = _string(json, 'name', maxLength: 60);
    final description = _string(
      json,
      'description',
      maxLength: maxStringLength,
    );
    final familyName = json['family'];
    if (familyName is! String ||
        !TemplateFamily.values.any((f) => f.name == familyName)) {
      throw const TemplateSchemaException(
        'The template has an unknown family.',
      );
    }
    final layoutName = json['layout'];
    final layout = TemplateLayout.tryParse(
      layoutName is String ? layoutName : null,
    );
    if (layout == null) {
      throw const TemplateSchemaException(
        'The template has an unknown layout.',
      );
    }
    final aspectRatio = json['aspectRatio'] is num
        ? (json['aspectRatio'] as num).toDouble()
        : 0.8;
    if (aspectRatio < 0.3 || aspectRatio > 2.5) {
      throw const TemplateSchemaException(
        'The template aspect ratio is out of range.',
      );
    }
    final rawTags = json['tags'];
    final tags = <String>[];
    if (rawTags != null) {
      if (rawTags is! List) {
        throw const TemplateSchemaException('Template tags must be a list.');
      }
      if (rawTags.length > maxTags) {
        throw const TemplateSchemaException('The template has too many tags.');
      }
      for (final tag in rawTags) {
        if (tag is! String || tag.length > 32) {
          throw const TemplateSchemaException(
            'Each template tag must be a short string.',
          );
        }
        tags.add(tag);
      }
    }
    return TemplateDefinition(
      id: id,
      name: name,
      description: description,
      family: TemplateFamily.fromName(familyName),
      layout: layout,
      primaryColor: _color(json, 'primaryColor'),
      secondaryColor: _color(json, 'secondaryColor'),
      backgroundColor: _color(json, 'backgroundColor'),
      tags: tags,
      aspectRatio: aspectRatio,
      animated: json['animated'] is bool ? json['animated'] as bool : false,
    );
  }

  static String _string(
    Map<String, dynamic> json,
    String key, {
    required int maxLength,
    RegExp? pattern,
  }) {
    final value = json[key];
    if (value is! String || value.trim().isEmpty) {
      throw TemplateSchemaException('The template field "$key" is required.');
    }
    if (value.length > maxLength) {
      throw TemplateSchemaException('The template field "$key" is too long.');
    }
    if (pattern != null && !pattern.hasMatch(value)) {
      throw TemplateSchemaException(
        'The template field "$key" has an invalid format.',
      );
    }
    return value;
  }

  static int _color(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! int || value < 0 || value > 0xFFFFFFFF) {
      throw TemplateSchemaException(
        'The template field "$key" must be an ARGB color.',
      );
    }
    return value;
  }
}
