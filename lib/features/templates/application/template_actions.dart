import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/media_item.dart';
import '../../../core/models/project.dart';
import '../../projects/application/project_providers.dart';
import '../data/template_catalog.dart';
import '../domain/template_definition.dart';

final _random = Random();

TemplateDefinition randomTemplateFor(MediaCategory category) {
  final templates = TemplateCatalog.forCategory(category);
  return templates[_random.nextInt(templates.length)];
}

Future<Project> createProjectFromTemplate(
  WidgetRef ref, {
  required TemplateDefinition template,
  MediaItem? media,
  String? title,
  String? subtitle,
  Map<String, String> text = const {},
}) {
  final projectTitle = (title ?? media?.title ?? template.name).trim();
  final projectSubtitle = (subtitle ?? media?.subtitle ?? '').trim();
  return ref
      .read(projectActionsProvider)
      .create(
        title: projectTitle,
        subtitle: projectSubtitle,
        category: media?.category ?? template.family.correspondingCategory,
        templateId: template.id,
        media: media,
        text: text,
      );
}
