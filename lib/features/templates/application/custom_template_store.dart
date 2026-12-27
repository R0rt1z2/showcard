import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/media_item.dart';
import '../../settings/application/settings_providers.dart';
import '../../settings/domain/settings_repository.dart';
import '../data/template_catalog.dart';
import '../domain/template_definition.dart';

class CustomTemplateStore {
  CustomTemplateStore(this._settings);

  static const storageKey = 'custom_templates_v1';

  final SettingsRepository _settings;

  Future<List<TemplateDefinition>> load() async {
    final raw = await _settings.readValue(storageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final templates = <TemplateDefinition>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          templates.add(
            TemplateSchema.fromJson(Map<String, dynamic>.from(item)),
          );
        } on TemplateSchemaException {
          continue;
        }
      }
      return templates;
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(List<TemplateDefinition> templates) async {
    await _settings.writeValue(
      storageKey,
      jsonEncode(templates.map((t) => t.toJson()).toList()),
    );
  }
}

class CustomTemplatesController
    extends AsyncNotifier<List<TemplateDefinition>> {
  @override
  Future<List<TemplateDefinition>> build() =>
      ref.watch(customTemplateStoreProvider).load();

  Future<TemplateDefinition> importTemplate(String raw) async {
    final template = TemplateSchema.decode(raw);
    if (TemplateCatalog.all.any((t) => t.id == template.id)) {
      throw const TemplateSchemaException(
        'A built-in template already uses this id.',
      );
    }
    final current = state.valueOrNull ?? await future;
    final next = [...current.where((t) => t.id != template.id), template];
    state = AsyncData(next);
    await ref.read(customTemplateStoreProvider).save(next);
    return template;
  }

  Future<void> removeTemplate(String id) async {
    final current = state.valueOrNull ?? await future;
    final next = current.where((t) => t.id != id).toList();
    state = AsyncData(next);
    await ref.read(customTemplateStoreProvider).save(next);
  }
}

final customTemplateStoreProvider = Provider<CustomTemplateStore>(
  (ref) => CustomTemplateStore(ref.watch(settingsRepositoryProvider)),
);

final customTemplatesControllerProvider =
    AsyncNotifierProvider<CustomTemplatesController, List<TemplateDefinition>>(
      CustomTemplatesController.new,
    );

final customTemplatesProvider = Provider<List<TemplateDefinition>>((ref) {
  return ref.watch(customTemplatesControllerProvider).valueOrNull ?? const [];
});

final allTemplatesProvider = Provider<List<TemplateDefinition>>((ref) {
  return TemplateCatalog.all;
});

TemplateDefinition resolveTemplate(
  List<TemplateDefinition> templates,
  String id,
) {
  for (final template in templates) {
    if (template.id == id) return template;
  }
  for (final template in templates) {
    if (template.id == 'minimal') return template;
  }
  return TemplateCatalog.byId(id);
}

List<TemplateDefinition> categoryTemplates(
  List<TemplateDefinition> templates,
  MediaCategory category,
) {
  final family = TemplateFamily.forCategory(category);
  final own = templates.where((t) => t.family == family).toList();
  if (family == TemplateFamily.universal) return templates;
  return [
    ...own,
    ...templates.where((t) => t.family == TemplateFamily.universal),
  ];
}
