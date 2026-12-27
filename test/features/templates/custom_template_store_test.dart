import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/features/settings/application/settings_providers.dart';
import 'package:showcard/features/settings/data/memory_settings_repository.dart';
import 'package:showcard/features/templates/application/custom_template_store.dart';
import 'package:showcard/features/templates/data/template_catalog.dart';
import 'package:showcard/features/templates/domain/template_definition.dart';

const _customTemplate = TemplateDefinition(
  id: 'my-custom-card',
  name: 'My Custom Card',
  description: 'Imported for a test.',
  family: TemplateFamily.universal,
  layout: TemplateLayout.minimal,
  primaryColor: 0xFFB8F36B,
  secondaryColor: 0xFF8FD9FF,
  backgroundColor: 0xFF101014,
  tags: ['custom'],
  aspectRatio: 0.8,
);

void main() {
  test(
    'imported templates persist, but stay out of the catalog for now',
    () async {
      final repository = MemorySettingsRepository();
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      await container.read(customTemplatesControllerProvider.future);
      expect(container.read(customTemplatesProvider), isEmpty);

      final controller = container.read(
        customTemplatesControllerProvider.notifier,
      );
      await controller.importTemplate(TemplateSchema.encode(_customTemplate));

      expect(container.read(customTemplatesProvider).map((t) => t.id), [
        'my-custom-card',
      ]);
      expect(
        container.read(allTemplatesProvider).length,
        TemplateCatalog.all.length,
      );
      expect(
        container
            .read(allTemplatesProvider)
            .any((t) => t.id == 'my-custom-card'),
        isFalse,
      );

      final second = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(second.dispose);
      addTearDown(container.dispose);
      final loaded = await second.read(
        customTemplatesControllerProvider.future,
      );
      expect(loaded.single.id, 'my-custom-card');

      await controller.removeTemplate('my-custom-card');
      expect(container.read(customTemplatesProvider), isEmpty);
    },
  );

  test('import rejects malformed payloads and built-in ids', () async {
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(customTemplatesControllerProvider.future);
    final controller = container.read(
      customTemplatesControllerProvider.notifier,
    );

    await expectLater(
      controller.importTemplate('not json'),
      throwsA(isA<TemplateSchemaException>()),
    );
    await expectLater(
      controller.importTemplate('{"format":"other","version":1,"template":{}}'),
      throwsA(isA<TemplateSchemaException>()),
    );

    final builtIn = Map<String, dynamic>.from(
      TemplateCatalog.all.first.toJson(),
    );
    await expectLater(
      controller.importTemplate(
        TemplateSchema.encode(TemplateSchema.fromJson(builtIn)),
      ),
      throwsA(isA<TemplateSchemaException>()),
    );
    expect(container.read(customTemplatesProvider), isEmpty);
  });

  test(
    'import replaces an existing custom template with the same id',
    () async {
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(
            MemorySettingsRepository(),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(customTemplatesControllerProvider.future);
      final controller = container.read(
        customTemplatesControllerProvider.notifier,
      );

      await controller.importTemplate(TemplateSchema.encode(_customTemplate));
      final renamed = TemplateDefinition(
        id: _customTemplate.id,
        name: 'Renamed Card',
        description: 'Second import.',
        family: TemplateFamily.universal,
        layout: TemplateLayout.minimal,
        primaryColor: 0xFFB8F36B,
        secondaryColor: 0xFF8FD9FF,
        backgroundColor: 0xFF101014,
      );
      await controller.importTemplate(TemplateSchema.encode(renamed));
      final custom = container.read(customTemplatesProvider);
      expect(custom.length, 1);
      expect(custom.single.name, 'Renamed Card');
    },
  );
}
