import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/media_item.dart';
import 'package:showcard/features/templates/data/template_catalog.dart';
import 'package:showcard/features/templates/domain/template_definition.dart';

void main() {
  group('TemplateCatalog', () {
    test('has the curated set of unique templates', () {
      expect(TemplateCatalog.all.length, 17);
      final ids = TemplateCatalog.all.map((t) => t.id).toSet();
      expect(ids.length, 17);
      expect(
        ids,
        isNot(
          containsAll([
            'cinematic',
            'editorial-magazine',
            'achievement-card',
            'editorial-review',
            'movie-ticket',
            'film-roll',
            'vintage',
            'retro',
          ]),
        ),
      );
    });

    test('every category has templates including universal ones', () {
      for (final family in TemplateFamily.values) {
        final templates = TemplateCatalog.forFamily(family);
        expect(templates, isNotEmpty, reason: 'family ${family.name}');
      }
      expect(
        TemplateCatalog.forCategory(MediaCategory.moviesAndSeries).length,
        greaterThan(TemplateCatalog.forFamily(TemplateFamily.movies).length),
      );
    });
  });

  group('TemplateSchema', () {
    test('round-trips a built-in template', () {
      final original = TemplateCatalog.all.first;
      final restored = TemplateSchema.decode(TemplateSchema.encode(original));
      expect(restored.toJson(), original.toJson());
    });

    test('rejects a wrong format envelope', () {
      expect(
        () => TemplateSchema.decode(
          '{"format":"other","version":1,"template":{}}',
        ),
        throwsA(isA<TemplateSchemaException>()),
      );
    });

    test('rejects a newer schema version', () {
      final raw = TemplateSchema.encode(TemplateCatalog.all.first)
          .replaceFirst('"version": 1', '"version": 99');
      expect(
        () => TemplateSchema.decode(raw),
        throwsA(isA<TemplateSchemaException>()),
      );
    });

    test('rejects an unknown layout', () {
      final envelope = {
        'format': TemplateSchema.formatId,
        'version': 1,
        'template': {
          'id': 'my-template',
          'name': 'My Template',
          'description': 'Test',
          'family': 'universal',
          'layout': 'evilCode',
          'primaryColor': 0xFF000000,
          'secondaryColor': 0xFF000000,
          'backgroundColor': 0xFF000000,
        },
      };
      expect(
        () => TemplateSchema.fromJson(
          Map<String, dynamic>.from(envelope['template'] as Map),
        ),
        throwsA(isA<TemplateSchemaException>()),
      );
    });

    test('rejects oversized text and bad ids', () {
      final base = Map<String, dynamic>.from(
        TemplateCatalog.all.first.toJson(),
      );
      expect(
        () => TemplateSchema.fromJson({...base, 'name': 'x' * 100}),
        throwsA(isA<TemplateSchemaException>()),
      );
      expect(
        () => TemplateSchema.fromJson({...base, 'id': 'Bad Id!'}),
        throwsA(isA<TemplateSchemaException>()),
      );
      expect(
        () => TemplateSchema.fromJson({...base, 'primaryColor': 'red'}),
        throwsA(isA<TemplateSchemaException>()),
      );
    });
  });
}
