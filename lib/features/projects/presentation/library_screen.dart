import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/project.dart';
import '../../../shared/theme/showcard_tokens.dart';
import '../../../shared/widgets/mesh_gradient.dart';
import '../../../shared/widgets/status_view.dart';
import '../../../shared/widgets/studio_header.dart';
import '../../../shared/widgets/surface_card.dart';
import '../application/project_providers.dart';
import 'project_dialogs.dart';
import 'project_preview.dart';

enum _LibraryFilter { all, drafts, saved }

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  _LibraryFilter _filter = _LibraryFilter.all;

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(projectsProvider);
    return Scaffold(
      backgroundColor: ShowcardTokens.canvas,
      body: StudioBackdrop(
        tint: const [
          ShowcardTokens.periwinkle,
          ShowcardTokens.lavender,
          ShowcardTokens.pink,
        ],
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ShowcardTokens.maxContentWidth,
              ),
              child: projectsAsync.when(
                loading: () => const Center(
                  child: LoadingState(message: 'Opening your library…'),
                ),
                error: (error, _) => ErrorState(
                  message: 'Your library could not be loaded.',
                  onRetry: () => ref.invalidate(projectsProvider),
                ),
                data: (projects) {
                  final filtered = switch (_filter) {
                    _LibraryFilter.all => projects,
                    _LibraryFilter.drafts =>
                      projects.where((p) => p.isDraft && !p.isSaved).toList(),
                    _LibraryFilter.saved =>
                      projects.where((p) => p.isSaved).toList(),
                  };
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      final hPad = wide
                          ? ShowcardTokens.gutterDesktop
                          : ShowcardTokens.gutterMobile;
                      return Column(
                        children: [
                          StudioHeader(
                            title: 'Library',
                            subtitle: projects.isEmpty
                                ? 'Drafts and saved cards stay on this device'
                                : '${projects.where((p) => p.isSaved).length} saved · ${projects.where((p) => p.isDraft && !p.isSaved).length} drafts',
                            horizontalPadding: hPad,
                          ),
                          Expanded(
                            child: CustomScrollView(
                              slivers: [
                                if (projects.isNotEmpty)
                                  SliverToBoxAdapter(
                                    child: Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        hPad,
                                        4,
                                        hPad,
                                        18,
                                      ),
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: Row(
                                          children: [
                                            for (final entry in {
                                              _LibraryFilter.all: (
                                                'All',
                                                projects.length,
                                              ),
                                              _LibraryFilter.drafts: (
                                                'Drafts',
                                                projects
                                                    .where(
                                                      (p) =>
                                                          p.isDraft &&
                                                          !p.isSaved,
                                                    )
                                                    .length,
                                              ),
                                              _LibraryFilter.saved: (
                                                'Saved',
                                                projects
                                                    .where((p) => p.isSaved)
                                                    .length,
                                              ),
                                            }.entries) ...[
                                              _FilterPill(
                                                label: entry.value.$1,
                                                count: entry.value.$2,
                                                selected: _filter == entry.key,
                                                onTap: () => setState(
                                                  () => _filter = entry.key,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                if (filtered.isEmpty)
                                  SliverFillRemaining(
                                    hasScrollBody: false,
                                    child: EmptyState(
                                      icon: Icons.collections_bookmark_outlined,
                                      title: projects.isEmpty
                                          ? 'No projects yet'
                                          : 'Nothing here yet',
                                      message: projects.isEmpty
                                          ? 'Paste a link or pick a template to start your first card.'
                                          : 'Switch the filter to see your other projects.',
                                      action: projects.isEmpty
                                          ? FilledButton.icon(
                                              onPressed: () => context.go('/'),
                                              icon: const Icon(
                                                Icons.add_rounded,
                                                size: 18,
                                              ),
                                              label: const Text('Start a card'),
                                            )
                                          : null,
                                    ),
                                  )
                                else
                                  SliverPadding(
                                    padding: EdgeInsets.fromLTRB(
                                      hPad,
                                      0,
                                      hPad,
                                      170,
                                    ),
                                    sliver: SliverLayoutBuilder(
                                      builder: (context, sliverConstraints) {
                                        final width =
                                            sliverConstraints.crossAxisExtent;
                                        final columns = width >= 1000
                                            ? 4
                                            : (width >= 640 ? 3 : 2);
                                        return SliverGrid(
                                          gridDelegate:
                                              SliverGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount: columns,
                                                mainAxisSpacing: 26,
                                                crossAxisSpacing: width >= 640
                                                    ? 20
                                                    : 14,
                                                childAspectRatio: 0.72,
                                              ),
                                          delegate: SliverChildBuilderDelegate(
                                            (context, index) => _ProjectTile(
                                              project: filtered[index],
                                            ),
                                            childCount: filtered.length,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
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
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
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
                fontSize: 13,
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
                fontSize: 12,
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

class _ProjectTile extends ConsumerWidget {
  const _ProjectTile({required this.project});
  final Project project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(projectActionsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: PressableScale(
            onTap: () => context.push('/library/project/${project.id}/edit'),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ShowcardTokens.panel,
                borderRadius: BorderRadius.circular(ShowcardTokens.radiusCard),
                border: Border.all(color: ShowcardTokens.line),
              ),
              child: Stack(
                children: [
                  Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: ShowcardTokens.shadowSoft,
                      ),
                      child: ProjectPreview(project: project, radius: 18),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: GlassBadge(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      color: ShowcardTokens.frostedDark,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: project.isSaved
                                  ? ShowcardTokens.text
                                  : ShowcardTokens.muted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            project.isSaved ? 'SAVED' : 'DRAFT',
                            style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 0.6,
                              fontWeight: FontWeight.w600,
                              color: project.isSaved
                                  ? ShowcardTokens.text
                                  : ShowcardTokens.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    project.subtitle.isNotEmpty
                        ? project.subtitle
                        : project.category.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ShowcardTokens.muted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Project actions',
              padding: EdgeInsets.zero,
              iconSize: 18,
              icon: const Icon(
                Icons.more_horiz_rounded,
                color: ShowcardTokens.muted,
              ),
              onSelected: (value) async {
                switch (value) {
                  case 'open':
                    context.push('/library/project/${project.id}/edit');
                  case 'rename':
                    final name = await showRenameProjectDialog(
                      context,
                      project.title,
                    );
                    if (name != null && name.isNotEmpty) {
                      await actions.rename(project, name);
                    }
                  case 'duplicate':
                    await actions.duplicate(project.id);
                  case 'delete':
                    final ok = await confirmDeleteProject(
                      context,
                      project.title,
                    );
                    if (ok) await actions.delete(project.id);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'open', height: 40, child: Text('Open')),
                PopupMenuItem(
                  value: 'rename',
                  height: 40,
                  child: Text('Rename'),
                ),
                PopupMenuItem(
                  value: 'duplicate',
                  height: 40,
                  child: Text('Duplicate'),
                ),
                PopupMenuItem(
                  value: 'delete',
                  height: 40,
                  child: Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
