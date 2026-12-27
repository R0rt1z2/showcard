import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/media_item.dart';
import '../../../shared/theme/showcard_tokens.dart';
import '../../../shared/widgets/artwork.dart';
import '../../templates/application/template_actions.dart';
import '../../templates/presentation/template_picker_sheet.dart';

enum MediaAction { pickTemplate, surprise }

Future<MediaAction?> showMediaDetailSheet(
  BuildContext context,
  MediaItem item,
) {
  return showModalBottomSheet<MediaAction>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (context) => _MediaDetailSheet(item: item),
  );
}

class _MediaDetailSheet extends StatelessWidget {
  const _MediaDetailSheet({required this.item});
  final MediaItem item;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return SafeArea(
      top: false,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        maxChildSize: 0.94,
        minChildSize: 0.45,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
          children: [
            Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: ShowcardTokens.shadowSoft,
                ),
                child: Artwork(
                  url: item.artworkUrl,
                  width: item.kind == MediaKind.music ? 184 : 156,
                  height: item.kind == MediaKind.music ? 184 : 224,
                  radius: 24,
                  fallbackIcon: _iconFor(item.kind),
                  fallbackLabel: item.title,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Center(
              child: Text(
                item.displayType.toUpperCase(),
                style: ShowcardType.eyebrow.copyWith(color: accent),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.title,
              textAlign: TextAlign.center,
              style: ShowcardType.title(
                context,
                size: 24,
              ).copyWith(height: 1.1),
            ),
            if (item.subtitle.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                item.subtitle,
                textAlign: TextAlign.center,
                style: ShowcardType.body.copyWith(color: ShowcardTokens.muted),
              ),
            ],
            if (item.year.isNotEmpty || item.genres.isNotEmpty) ...[
              const SizedBox(height: 8),
              Center(
                child: Text(
                  [
                    item.year,
                    item.genres,
                  ].where((s) => s.isNotEmpty).join('  ·  '),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: ShowcardTokens.textSoft,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (item.overview.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                item.overview,
                style: ShowcardType.body.copyWith(
                  color: ShowcardTokens.muted,
                  height: 1.55,
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.of(context).pop(MediaAction.pickTemplate),
              icon: const Icon(Icons.grid_view_rounded, size: 17),
              label: const Text('Choose a template'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pop(MediaAction.surprise),
              icon: const Icon(Icons.casino_outlined, size: 17),
              label: const Text('Surprise me with a random template'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(MediaKind kind) => switch (kind) {
    MediaKind.movie || MediaKind.tvShow => Icons.movie_creation_outlined,
    MediaKind.music => Icons.album_outlined,
    MediaKind.game => Icons.sports_esports_outlined,
    MediaKind.other => Icons.image_outlined,
  };
}

Future<void> runMediaAction(
  BuildContext context,
  WidgetRef ref,
  MediaItem item,
  MediaAction action,
) async {
  final selected = switch (action) {
    MediaAction.pickTemplate => await showTemplatePicker(
      context,
      category: item.category,
      media: item,
      heading: item.title,
    ),
    MediaAction.surprise => randomTemplateFor(item.category),
  };
  if (selected == null || !context.mounted) return;
  final project = await createProjectFromTemplate(
    ref,
    template: selected,
    media: item,
  );
  if (!context.mounted) return;
  context.push('/library/project/${project.id}');
}
