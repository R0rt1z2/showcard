import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/app_settings.dart';
import 'package:showcard/core/models/card_design.dart';
import 'package:showcard/core/models/project.dart';

void main() {
  group('CardDesign', () {
    test('defaults keep the template look', () {
      const design = CardDesign();
      expect(design.title, isNull);
      expect(design.font, CardFontChoice.template);
      expect(design.textScale, 1.0);
      expect(design.aspectRatio, isNull);
      expect(design.artworkZoom, 1.0);
      expect(design.cdSpin, isTrue);
      expect(design.vinylRecordColor, isNull);
      expect(design.vinylLabelColor, isNull);
      expect(design.vinylLabelImageUrl, isNull);
      expect(design.cdDiscImageUrl, isNull);
    });

    test('round-trips edits through JSON', () {
      const design = CardDesign(
        title: 'Blue Monday',
        subtitle: 'New Order',
        lyrics: 'How does it feel',
        artworkUrl: 'https://example.com/art.jpg',
        primaryColor: 0xFFB8F36B,
        textColor: 0xFFFFFFFF,
        useGradientText: true,
        font: CardFontChoice.serif,
        textScale: 1.25,
        letterSpacing: 1.5,
        textCase: CardTextCase.upper,
        aspectRatio: 0.8,
        cornerRadius: 24,
        artworkZoom: 1.4,
      );
      final restored = CardDesign.fromJson(design.toJson());
      expect(restored.toJson(), design.toJson());
      expect(restored.font, CardFontChoice.serif);
      expect(restored.textCase, CardTextCase.upper);
      expect(restored.useGradientText, isTrue);
    });

    test('clamps out-of-range and ignores bad values', () {
      final restored = CardDesign.fromJson({
        'textScale': 99,
        'letterSpacing': -50,
        'aspectRatio': 0.01,
        'cornerRadius': 400,
        'artworkZoom': 9,
        'primaryColor': 'red',
        'font': 'comic',
        'textCase': 42,
      });
      expect(restored.textScale, CardDesign.maxTextScale);
      expect(restored.letterSpacing, CardDesign.minLetterSpacing);
      expect(restored.aspectRatio, CardDesign.minAspectRatio);
      expect(restored.cornerRadius, CardDesign.maxCornerRadius);
      expect(restored.artworkZoom, CardDesign.maxArtworkZoom);
      expect(restored.primaryColor, isNull);
      expect(restored.font, CardFontChoice.template);
      expect(restored.textCase, CardTextCase.none);
    });

    test('copyWith can clear aspect ratio and corner radius', () {
      const design = CardDesign(aspectRatio: 1.0, cornerRadius: 20);
      final cleared = design.copyWith(
        clearAspectRatio: true,
        clearCornerRadius: true,
      );
      expect(cleared.aspectRatio, isNull);
      expect(cleared.cornerRadius, isNull);
      expect(cleared.textScale, 1.0);
    });

    test(
      'template options default on, round-trip and stay backward compatible',
      () {
        const defaults = CardDesign();
        expect(defaults.vinylSpin, isTrue);
        expect(defaults.vinylTonearm, isTrue);
        expect(defaults.cdShowDisc, isTrue);
        expect(defaults.cdShowSpine, isTrue);

        const tuned = CardDesign(
          vinylSpin: false,
          vinylTonearm: false,
          cdShowDisc: false,
          cdShowSpine: false,
          cdSpin: false,
          vinylRecordColor: 0xFFCC3344,
          vinylLabelColor: 0xFF22AA66,
          vinylLabelImageUrl: 'https://example.com/label.jpg',
          cdDiscImageUrl: 'https://example.com/cd.jpg',
        );
        final restored = CardDesign.fromJson(tuned.toJson());
        expect(restored.vinylSpin, isFalse);
        expect(restored.vinylTonearm, isFalse);
        expect(restored.cdShowDisc, isFalse);
        expect(restored.cdShowSpine, isFalse);
        expect(restored.cdSpin, isFalse);
        expect(restored.vinylRecordColor, 0xFFCC3344);
        expect(restored.vinylLabelColor, 0xFF22AA66);
        expect(restored.vinylLabelImageUrl, 'https://example.com/label.jpg');
        expect(restored.cdDiscImageUrl, 'https://example.com/cd.jpg');
        expect(restored.copyWith(cdShowDisc: true).cdShowDisc, isTrue);
        final cleared = restored.copyWith(
          clearVinylRecordColor: true,
          clearVinylLabelColor: true,
          clearVinylLabelImageUrl: true,
          clearCdDiscImageUrl: true,
        );
        expect(cleared.vinylRecordColor, isNull);
        expect(cleared.vinylLabelColor, isNull);
        expect(cleared.vinylLabelImageUrl, isNull);
        expect(cleared.cdDiscImageUrl, isNull);

        final legacy = CardDesign.fromJson({'title': 'Legacy card'});
        expect(legacy.vinylSpin, isTrue);
        expect(legacy.vinylTonearm, isTrue);
        expect(legacy.cdShowDisc, isTrue);
        expect(legacy.cdShowSpine, isTrue);
        expect(legacy.cdSpin, isTrue);
        expect(legacy.vinylRecordColor, isNull);
        expect(legacy.vinylLabelColor, isNull);
      },
    );

    test('readCardDesign reads the design saved in a project document', () {
      final document = ProjectDocument(
        templateId: 'lyrics-card',
        canvas: {
          'design': const CardDesign(
            title: 'Saved title',
            font: CardFontChoice.mono,
          ).toJson(),
        },
      );
      final restored = ProjectDocument.fromJson(document.toJson());
      final design = readCardDesign(restored);
      expect(design.title, 'Saved title');
      expect(design.font, CardFontChoice.mono);
    });

    test('readCardDesign falls back on missing or broken canvas data', () {
      expect(readCardDesign(const ProjectDocument()).title, isNull);
      expect(
        readCardDesign(const ProjectDocument(canvas: {'design': 'oops'}))
            .textScale,
        1.0,
      );
      expect(
        readCardDesign(
          const ProjectDocument(
            canvas: {
              'design': {'textScale': 'big'},
            },
          ),
        ).textScale,
        1.0,
      );
    });
    test('synced lyrics persist with the design and can be cleared', () {
      const design = CardDesign(
        lyrics: 'First line\nSecond line',
        syncedLyrics: '[00:00.00] First line\n[00:02.50] Second line',
        liveSyncedLyrics: '[00:00.00] Full first\n[00:03.00] Full second',
      );
      final restored = CardDesign.fromJson(design.toJson());
      expect(restored.syncedLyrics, design.syncedLyrics);
      expect(restored.liveSyncedLyrics, design.liveSyncedLyrics);
      expect(restored.toJson()['syncedLyrics'], design.syncedLyrics);
      expect(restored.copyWith(clearSyncedLyrics: true).syncedLyrics, isNull);
      expect(CardDesign.fromJson(const {}).syncedLyrics, isNull);
    });
  });

  test('default export format stays PNG in app settings', () {
    expect(AppSettings.defaults.defaultExportFormat, ExportFormat.png);
  });
}
