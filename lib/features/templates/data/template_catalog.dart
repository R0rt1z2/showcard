import '../../../core/models/media_item.dart';
import '../domain/template_definition.dart';

abstract final class TemplateCatalog {
  static const List<TemplateDefinition> all = [
    TemplateDefinition(
      id: 'vinyl-experience',
      name: 'Vinyl Experience',
      description: 'Album sleeve with an exposed, spinning record and custom center label.',
      family: TemplateFamily.music,
      layout: TemplateLayout.vinylExperience,
      primaryColor: 0xFFF5B54B,
      secondaryColor: 0xFFE05A2B,
      backgroundColor: 0xFF121014,
      tags: ['vinyl', 'album', 'animated'],
      aspectRatio: 1.0,
      animated: true,
    ),
    TemplateDefinition(
      id: 'cd-jewel-case',
      name: 'CD / Jewel Case',
      description: 'Glossy jewel case with a visible disc edge and spine.',
      family: TemplateFamily.music,
      layout: TemplateLayout.cdJewelCase,
      primaryColor: 0xFF8FD9FF,
      secondaryColor: 0xFF3E6DFF,
      backgroundColor: 0xFF10131A,
      tags: ['cd', 'retro', 'physical'],
      aspectRatio: 1.0,
    ),
    TemplateDefinition(
      id: 'cassette',
      name: 'Cassette Experience',
      description:
          'Smoked tape shell with a cover-art paper label and twin reels.',
      family: TemplateFamily.music,
      layout: TemplateLayout.cassette,
      primaryColor: 0xFFFF9C83,
      secondaryColor: 0xFFFFD479,
      backgroundColor: 0xFF16110F,
      tags: ['cassette', 'retro', 'tape'],
      aspectRatio: 1.5,
    ),
    TemplateDefinition(
      id: 'music-player',
      name: 'Music Player',
      description:
          'Now-playing screen with artwork, progress bar and controls.',
      family: TemplateFamily.music,
      layout: TemplateLayout.musicPlayer,
      primaryColor: 0xFFB48CFF,
      secondaryColor: 0xFF6D4AFF,
      backgroundColor: 0xFF100E16,
      tags: ['player', 'clean', 'ui'],
      aspectRatio: 0.72,
    ),
    TemplateDefinition(
      id: 'lyrics-card',
      name: 'Lyrics Card',
      description: 'Centered lyric lines with one highlighted line and a small artwork badge.',
      family: TemplateFamily.music,
      layout: TemplateLayout.lyricsCard,
      primaryColor: 0xFFFF7D6E,
      secondaryColor: 0xFF3F8F5A,
      backgroundColor: 0xFF0D1210,
      tags: ['lyrics', 'text', 'spotlight'],
      aspectRatio: 0.8,
    ),
    TemplateDefinition(
      id: 'audio-visualizer',
      name: 'Audio Visualizer',
      description:
          'Soft-focus artwork with a stylized graphic equalizer spectrum.',
      family: TemplateFamily.music,
      layout: TemplateLayout.audioVisualizer,
      primaryColor: 0xFF52E5C4,
      secondaryColor: 0xFF1F8FFF,
      backgroundColor: 0xFF0A1116,
      tags: ['visualizer', 'spectrum', 'animated'],
      aspectRatio: 0.85,
      animated: true,
    ),
    TemplateDefinition(
      id: 'record-collector',
      name: 'Record Collector',
      description: 'A crate of tilted record sleeves with spine labels.',
      family: TemplateFamily.music,
      layout: TemplateLayout.recordCollector,
      primaryColor: 0xFFFFD479,
      secondaryColor: 0xFFE05A2B,
      backgroundColor: 0xFF120F0B,
      tags: ['vinyl', 'collection', 'stack'],
      aspectRatio: 1.0,
    ),

    TemplateDefinition(
      id: 'cinematic-poster',
      name: 'Cinematic Poster',
      description:
          'Full-bleed poster art with a dark fade and bold uppercase title.',
      family: TemplateFamily.movies,
      layout: TemplateLayout.cinematicPoster,
      primaryColor: 0xFFFF6B5E,
      secondaryColor: 0xFF2A1B44,
      backgroundColor: 0xFF0A0A0D,
      tags: ['poster', 'film', 'dramatic'],
      aspectRatio: 2 / 3,
    ),
    TemplateDefinition(
      id: 'minimal-film-card',
      name: 'Minimal Film Card',
      description: 'Quiet typography, thin rules and a small film still.',
      family: TemplateFamily.movies,
      layout: TemplateLayout.minimalFilmCard,
      primaryColor: 0xFFEDEDED,
      secondaryColor: 0xFF6E6E77,
      backgroundColor: 0xFF0E0E11,
      tags: ['minimal', 'film', 'quiet'],
      aspectRatio: 0.8,
    ),

    TemplateDefinition(
      id: 'game-collectible',
      name: 'Game Collectible',
      description: 'Framed collectible with platform badge and rarity glow.',
      family: TemplateFamily.games,
      layout: TemplateLayout.gameCollectible,
      primaryColor: 0xFF8FD9FF,
      secondaryColor: 0xFF3B5BFF,
      backgroundColor: 0xFF0B101A,
      tags: ['collectible', 'badge', 'glow'],
      aspectRatio: 0.78,
    ),
    TemplateDefinition(
      id: 'holo-trading-card',
      name: 'Holographic Trading Card',
      description: 'Tilted trading card with rainbow foil sheen and stat bars.',
      family: TemplateFamily.games,
      layout: TemplateLayout.holoTradingCard,
      primaryColor: 0xFFC8A8FF,
      secondaryColor: 0xFF5CE1E6,
      backgroundColor: 0xFF0C0B14,
      tags: ['holo', 'trading', 'foil'],
      aspectRatio: 0.7,
    ),
    TemplateDefinition(
      id: 'game-cover',
      name: 'Game Cover',
      description:
          'Full artefact artwork with a bold title band and platform row.',
      family: TemplateFamily.games,
      layout: TemplateLayout.gameCover,
      primaryColor: 0xFFFF9C83,
      secondaryColor: 0xFF6B2DFF,
      backgroundColor: 0xFF0C0C10,
      tags: ['cover', 'artwork', 'bold'],
      aspectRatio: 0.75,
    ),

    TemplateDefinition(
      id: 'classic-card',
      name: 'Classic Card',
      description: 'Blurred artwork backdrop with a glass window, poster frame and clean title block.',
      family: TemplateFamily.universal,
      layout: TemplateLayout.classicCard,
      primaryColor: 0xFFFF7D6E,
      secondaryColor: 0xFF2A2A31,
      backgroundColor: 0xFF0B0B0D,
      tags: ['classic', 'card', 'poster'],
      aspectRatio: 9 / 16,
    ),
    TemplateDefinition(
      id: 'moodboard-collage',
      name: 'Moodboard / Collage',
      description:
          'Overlapping tiles held by tape, for a mix of images and type.',
      family: TemplateFamily.universal,
      layout: TemplateLayout.moodboard,
      primaryColor: 0xFFFFB4A2,
      secondaryColor: 0xFFA8D8FF,
      backgroundColor: 0xFF111015,
      tags: ['collage', 'moodboard', 'tiles'],
      aspectRatio: 0.82,
    ),
    TemplateDefinition(
      id: 'scrapbook',
      name: 'Scrapbook',
      description:
          'Tilted polaroid print with hand-written caption and sticker.',
      family: TemplateFamily.universal,
      layout: TemplateLayout.scrapbook,
      primaryColor: 0xFFF5E6C8,
      secondaryColor: 0xFFE8A87C,
      backgroundColor: 0xFF14120E,
      tags: ['scrapbook', 'polaroid', 'paper'],
      aspectRatio: 0.78,
    ),
    TemplateDefinition(
      id: 'minimal',
      name: 'Minimal',
      description:
          'Generous negative space, fine border and a single accent dot.',
      family: TemplateFamily.universal,
      layout: TemplateLayout.minimal,
      primaryColor: 0xFFFF7D6E,
      secondaryColor: 0xFF9A97A3,
      backgroundColor: 0xFF0F0F12,
      tags: ['minimal', 'clean', 'type'],
      aspectRatio: 0.8,
    ),
    TemplateDefinition(
      id: 'quote-memory',
      name: 'Quote / Memory Card',
      description: 'Oversized quotation mark with editorial lines for a quote or memory.',
      family: TemplateFamily.universal,
      layout: TemplateLayout.quoteCard,
      primaryColor: 0xFFB48CFF,
      secondaryColor: 0xFF7B5CFF,
      backgroundColor: 0xFF0F0E16,
      tags: ['quote', 'memory', 'lyrics'],
      aspectRatio: 0.8,
    ),
  ];

  static TemplateDefinition byId(String id) {
    return all.firstWhere(
      (template) => template.id == id,
      orElse: () => all.firstWhere((t) => t.id == 'minimal'),
    );
  }

  static List<TemplateDefinition> forFamily(TemplateFamily family) =>
      all.where((template) => template.family == family).toList();

  static List<TemplateDefinition> forCategory(MediaCategory category) {
    final family = TemplateFamily.forCategory(category);
    final own = forFamily(family);
    if (family == TemplateFamily.universal) return own;
    return [...own, ...forFamily(TemplateFamily.universal)];
  }

  static List<TemplateDefinition> featured({int limit = 8}) {
    const ids = [
      'classic-card',
      'vinyl-experience',
      'cinematic-poster',
      'holo-trading-card',
      'lyrics-card',
      'minimal-film-card',
    ];
    return ids.take(limit).map(byId).toList();
  }
}
