import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/media_item.dart';
import '../../../shared/theme/showcard_tokens.dart';
import '../../../shared/widgets/mesh_gradient.dart';
import '../../../shared/widgets/surface_card.dart';
import '../application/custom_template_store.dart';
import '../application/template_actions.dart';
import '../domain/template_definition.dart';
import 'template_preview.dart';

Future<TemplateDefinition?> showTemplatePicker(
  BuildContext context, {
  required MediaCategory category,
  MediaItem? media,
  String? heading,
}) {
  return showModalBottomSheet<TemplateDefinition>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (context) => _TemplatePickerSheet(
      category: category,
      media: media,
      heading: heading,
    ),
  );
}

class _TemplatePickerSheet extends ConsumerWidget {
  const _TemplatePickerSheet({
    required this.category,
    this.media,
    this.heading,
  });
  final MediaCategory category;
  final MediaItem? media;
  final String? heading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templates = categoryTemplates(
      ref.watch(allTemplatesProvider),
      category,
    );
    final accent = Theme.of(context).colorScheme.primary;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.86,
      maxChildSize: 0.94,
      minChildSize: 0.5,
      builder: (context, controller) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 12, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CHOOSE A TEMPLATE',
                        style: ShowcardType.eyebrow.copyWith(color: accent),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        heading?.trim().isNotEmpty == true
                            ? heading!
                            : category.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ShowcardType.title(context, size: 21),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${templates.length} styles ready for the studio',
                        style: ShowcardType.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 620 ? 3 : 2;
                const gap = 14.0;
                final tileWidth =
                    (constraints.maxWidth - 40 - gap * (columns - 1)) / columns;
                return GridView.builder(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 72),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 22,
                    crossAxisSpacing: gap,
                    mainAxisExtent: tileWidth + 58,
                  ),
                  itemCount: templates.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _SurpriseTile(
                        category: category,
                        onTap: () =>
                            Navigator.of(context)
                                .pop(randomTemplateFor(category)),
                      );
                    }
                    final template = templates[index - 1];
                    return _PickerTile(
                      template: template,
                      media: media,
                      onTap: () => Navigator.of(context).pop(template),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({required this.template, required this.onTap, this.media});
  final TemplateDefinition template;
  final MediaItem? media;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Hero(
              tag: 'template-${template.id}-${media?.id ?? 'blank'}',
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: ShowcardTokens.shadowSoft,
                ),
                child: TemplatePreview(
                  template: template,
                  media: media,
                  radius: 22,
                  animate: false,
                  aspectRatioOverride: 1,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            template.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          ),
          const SizedBox(height: 2),
          Text(
            template.family.label,
            style: const TextStyle(color: ShowcardTokens.muted, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

class _SurpriseTile extends StatelessWidget {
  const _SurpriseTile({required this.category, required this.onTap});
  final MediaCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 1,
        child: MeshGradient(
          radius: ShowcardTokens.radiusCard,
          seed: 1,
          opacity: 0.9,
          scrim: true,
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GlassBadge(
                size: 42,
                padding: EdgeInsets.zero,
                child: const Icon(
                  Icons.casino_outlined,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Surprise me',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Random style',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.84),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
