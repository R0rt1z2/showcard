import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/app_settings.dart';
import 'package:showcard/core/models/media_item.dart';
import 'package:showcard/core/models/project.dart';

void main() {
  test('ProjectDocument round-trips through JSON', () {
    const document = ProjectDocument(
      media: MediaItem(
        id: 'tmdb_603',
        provider: 'tmdb',
        kind: MediaKind.movie,
        title: 'The Matrix',
        subtitle: '1999',
        artworkUrl: 'https://example.com/poster.jpg',
        previewUrl: 'https://example.com/preview.m4a',
        year: '1999',
      ),
      templateId: 'cinematic-poster',
      text: {'title': 'The Matrix', 'lyrics': 'Line one\nLine two'},
    );
    final restored = ProjectDocument.fromJson(document.toJson());
    expect(restored.schemaVersion, ProjectDocument.currentSchemaVersion);
    expect(restored.templateId, 'cinematic-poster');
    expect(restored.media?.title, 'The Matrix');
    expect(restored.media?.kind, MediaKind.movie);
    expect(restored.media?.previewUrl, 'https://example.com/preview.m4a');
    expect(restored.text['lyrics'], 'Line one\nLine two');
  });

  test('AppSettings decode falls back to defaults on bad data', () {
    expect(
      AppSettings.decode(null).accentColorValue,
      AccentPalette.defaultColorValue,
    );
    expect(
      AppSettings.decode('not json').navigationStyle,
      NavigationStyle.material,
    );
    final settings = AppSettings.defaults.copyWith(
      navigationStyle: NavigationStyle.floating,
      interfaceMaterial: InterfaceMaterial.glass,
      defaultExportFormat: ExportFormat.mp4,
      accentColorValue: 0xFFB59CFF,
    );
    final restored = AppSettings.decode(settings.encode());
    expect(restored.navigationStyle, NavigationStyle.floating);
    expect(restored.interfaceMaterial, InterfaceMaterial.glass);
    expect(restored.defaultExportFormat, ExportFormat.mp4);
    expect(restored.accentColorValue, 0xFFB59CFF);
  });

  test('ExperimentalSettings round-trips separately from app settings', () {
    final experimental = ExperimentalSettings.defaults.copyWith(
      blur: 30,
      glowStrength: 0.4,
      animationSpeed: 1.5,
    );
    final restored = ExperimentalSettings.decode(experimental.encode());
    expect(restored.blur, 30);
    expect(restored.glowStrength, 0.4);
    expect(restored.animationSpeed, 1.5);
    expect(
      ExperimentalSettings.decode('{}').blur,
      ExperimentalSettings.defaults.blur,
    );
  });
}
