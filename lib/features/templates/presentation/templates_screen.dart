import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/media_item.dart';
import '../../../shared/theme/showcard_tokens.dart';
import '../../../shared/widgets/mesh_gradient.dart';
import '../../../shared/widgets/studio_header.dart';
import '../../../shared/widgets/surface_card.dart';
import '../application/template_actions.dart';
import '../data/template_catalog.dart';
import '../domain/template_definition.dart';
import 'template_preview.dart';

class TemplatesScreen extends ConsumerStatefulWidget {
  const TemplatesScreen({super.key});

  @override
  ConsumerState<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends ConsumerState<TemplatesScreen> {
  TemplateFamily? _filter;

  @override
  Widget build(BuildContext context) {
    final all = TemplateCatalog.all;
    final templates = _filter == null
        ? all
        : all.where((t) => t.family == _filter).toList();
    final hero = TemplateCatalog.byId('classic-card');
    return Scaffold(
      backgroundColor: ShowcardTokens.canvas,
      body: StudioBackdrop(
        tint: const [
          ShowcardTokens.lavender,
          ShowcardTokens.coral,
          ShowcardTokens.periwinkle,
        ],
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ShowcardTokens.maxContentWidth,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final hPad = wide
                      ? ShowcardTokens.gutterDesktop
                      : ShowcardTokens.gutterMobile;
                  final contentWidth = constraints.maxWidth - hPad * 2;
                  final columns = contentWidth >= 1000
                      ? 4
                      : (contentWidth >= 640 ? 3 : 2);
                  final gridGap = contentWidth >= 640 ? 20.0 : 14.0;
                  final tileWidth =
                      (contentWidth - gridGap * (columns - 1)) / columns;
                  final tileExtent = tileWidth + 104;
                  return Column(
                    children: [
                      StudioHeader(
                        title: 'Templates',
                        subtitle: '${all.length} built-in styles',
                        horizontalPadding: hPad,
                        leading: StudioIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onTap: () => context.canPop()
                              ? context.pop()
                              : context.go('/'),
                        ),
                        actions: [
                          StudioIconButton(
                            icon: Icons.casino_outlined,
                            tooltip: 'Surprise me',
                            onTap: () => _createBlank(
                              context,
                              randomTemplateFor(MediaCategory.blankStudio),
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: CustomScrollView(
                          slivers: [
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 0),
                              sliver: SliverList.list(
                                children: [
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 560,
                                    ),
                                    child: Text(
                                      'Every template opens in the studio with live typography, palette, layers and export. Pick one and make it yours.',
                                      style: ShowcardType.body.copyWith(
                                        color: ShowcardTokens.muted,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: wide ? 28 : 20),
                                  _FeaturedTemplate(
                                    template: hero,
                                    wide: wide,
                                    onUse: () => _createBlank(context, hero),
                                  ),
                                  SizedBox(height: wide ? 32 : 24),
                                  SizedBox(
                                    height: 38,
                                    child: ListView(
                                      scrollDirection: Axis.horizontal,
                                      children: [
                                        _FilterPill(
                                          label: 'All',
                                          count: all.length,
                                          selected: _filter == null,
                                          onTap: () =>
                                              setState(() => _filter = null),
                                        ),
                                        for (final family
                                            in TemplateFamily.values) ...[
                                          const SizedBox(width: 8),
                                          _FilterPill(
                                            label: family.label,
                                            count: all
                                                .where(
                                                  (t) => t.family == family,
                                                )
                                                .length,
                                            selected: _filter == family,
                                            onTap: () => setState(
                                              () => _filter = family,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                ],
                              ),
                            ),
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 150),
                              sliver: SliverGrid(
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: columns,
                                      mainAxisSpacing: 26,
                                      crossAxisSpacing: gridGap,
                                      mainAxisExtent: tileExtent,
                                    ),
                                delegate: SliverChildBuilderDelegate((
                                  context,
                                  index,
                                ) {
                                  final template = templates[index];
                                  return _TemplateGalleryTile(
                                    template: template,
                                    onTap: () =>
                                        _createBlank(context, template),
                                  );
                                }, childCount: templates.length),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _createBlank(
    BuildContext context,
    TemplateDefinition template,
  ) async {
    final project = await createProjectFromTemplate(ref, template: template);
    if (!context.mounted) return;
    context.push('/library/project/${project.id}/edit');
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: ShowcardTokens.durFast,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? ShowcardTokens.text : ShowcardTokens.panel,
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusPill),
          border: Border.all(
            color: selected ? ShowcardTokens.text : ShowcardTokens.line,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected
                    ? ShowcardTokens.accentInk
                    : ShowcardTokens.textSoft,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: selected
                    ? ShowcardTokens.accentInk.withValues(alpha: 0.55)
                    : ShowcardTokens.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedTemplate extends StatelessWidget {
  const _FeaturedTemplate({
    required this.template,
    required this.wide,
    required this.onUse,
  });
  final TemplateDefinition template;
  final bool wide;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final preview = SizedBox(
      width: wide ? 260 : 200,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: ShowcardTokens.shadowSoft,
            ),
            child: RepaintBoundary(
              child: TemplatePreview(
                template: template,
                radius: 24,
                animate: false,
              ),
            ),
          ),
          const Positioned(
            top: 10,
            right: 10,
            child: GlassBadge(
              size: 36,
              padding: EdgeInsets.zero,
              child: Icon(
                Icons.add_to_photos_outlined,
                size: 16,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'FEATURED · ${template.family.label.toUpperCase()}',
          style: ShowcardType.eyebrow.copyWith(
            color: Colors.white.withValues(alpha: 0.9),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          template.name,
          style: ShowcardType.display(wide ? 40 : 28)
              .copyWith(color: ShowcardTokens.text),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Text(
            '${template.description} Open it in the studio, swap the artwork, restyle the type and export a finished card.',
            style: ShowcardType.body.copyWith(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 15,
            ),
          ),
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          onPressed: onUse,
          icon: const Icon(Icons.add_to_photos_outlined, size: 17),
          label: const Text('Use this template'),
        ),
      ],
    );
    return MeshGradient(
      radius: ShowcardTokens.radiusXl,
      opacity: 0.9,
      scrim: true,
      padding: EdgeInsets.all(wide ? 30 : 22),
      child: wide
          ? Row(
              children: [
                Expanded(child: copy),
                const SizedBox(width: 32),
                preview,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: preview),
                const SizedBox(height: 24),
                copy,
              ],
            ),
    );
  }
}

class _TemplateGalleryTile extends StatelessWidget {
  const _TemplateGalleryTile({required this.template, required this.onTap});
  final TemplateDefinition template;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: PressableScale(
            onTap: onTap,
            child: RepaintBoundary(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: ShowcardTokens.shadowSoft,
                ),
                child: TemplatePreview(
                  template: template,
                  radius: 24,
                  animate: false,
                  aspectRatioOverride: 1,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                template.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            if (template.animated)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(
                  Icons.motion_photos_on_outlined,
                  size: 13,
                  color: accent,
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          template.family.label,
          style: const TextStyle(
            color: ShowcardTokens.muted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          template.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: ShowcardType.bodySmall.copyWith(fontSize: 12.5, height: 1.32),
        ),
      ],
    );
  }
}
