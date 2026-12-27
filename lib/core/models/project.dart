import 'media_item.dart';

class ProjectDocument {
  const ProjectDocument({
    this.schemaVersion = currentSchemaVersion,
    this.media,
    this.templateId = 'minimal',
    this.canvas = const {},
    this.text = const {},
  });

  static const currentSchemaVersion = 2;

  final int schemaVersion;
  final MediaItem? media;
  final String templateId;

  final Map<String, dynamic> canvas;

  final Map<String, String> text;

  Map<String, dynamic> toJson() => {
    'schemaVersion': currentSchemaVersion,
    'media': media?.toJson(),
    'templateId': templateId,
    'canvas': canvas,
    'text': text,
  };

  factory ProjectDocument.fromJson(Map<String, dynamic> json) {
    final mediaJson = json['media'];
    final rawText = json['text'];
    return ProjectDocument(
      schemaVersion: json['schemaVersion'] as int? ?? currentSchemaVersion,
      media: mediaJson is Map<String, dynamic>
          ? MediaItem.fromJson(mediaJson)
          : null,
      templateId: json['templateId'] as String? ?? 'minimal',
      canvas: Map<String, dynamic>.from(json['canvas'] as Map? ?? const {}),
      text: rawText is Map
          ? rawText.map(
              (key, value) => MapEntry(key.toString(), value?.toString() ?? ''),
            )
          : const {},
    );
  }
}

class Project {
  const Project({
    required this.id,
    required this.title,
    this.subtitle = '',
    required this.category,
    required this.templateId,
    this.thumbnailUrl,
    this.isDraft = true,
    this.isSaved = false,
    required this.createdAt,
    required this.updatedAt,
    this.document = const ProjectDocument(),
  });

  final String id;
  final String title;
  final String subtitle;
  final MediaCategory category;
  final String templateId;
  final String? thumbnailUrl;
  final bool isDraft;
  final bool isSaved;
  final DateTime createdAt;
  final DateTime updatedAt;
  final ProjectDocument document;

  Project copyWith({
    String? id,
    String? title,
    String? subtitle,
    MediaCategory? category,
    String? templateId,
    String? thumbnailUrl,
    bool? isDraft,
    bool? isSaved,
    DateTime? createdAt,
    DateTime? updatedAt,
    ProjectDocument? document,
  }) => Project(
    id: id ?? this.id,
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    category: category ?? this.category,
    templateId: templateId ?? this.templateId,
    thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
    isDraft: isDraft ?? this.isDraft,
    isSaved: isSaved ?? this.isSaved,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    document: document ?? this.document,
  );
}
