import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/project.dart';
import '../../../shared/theme/showcard_tokens.dart';
import '../../../shared/widgets/status_view.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../templates/application/custom_template_store.dart';
import '../application/project_providers.dart';
import 'project_dialogs.dart';
import 'project_preview.dart';

class ProjectScreen extends ConsumerWidget {
  const ProjectScreen({required this.projectId, super.key});
  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(projectByIdProvider(projectId));
    return Scaffold(
      appBar: AppBar(
        title: Text(async.valueOrNull?.title ?? 'Project'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/library'),
        ),
      ),
      body: async.when(
        loading: () => const Center(child: LoadingState()),
        error: (error, _) => ErrorState(
          message: 'This project could not be opened.',
          onRetry: () => ref.invalidate(projectByIdProvider(projectId)),
        ),
        data: (project) {
          if (project == null) {
            return EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Project not found',
              message: 'It may have been deleted from this device.',
              action: FilledButton(
                onPressed: () => context.go('/library'),
                child: const Text('Open library'),
              ),
            );
          }
          return _ProjectBody(project: project);
        },
      ),
    );
  }
}

class _ProjectBody extends ConsumerWidget {
  const _ProjectBody({required this.project});
  final Project project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(projectActionsProvider);
    final template = resolveTemplate(
      ref.watch(allTemplatesProvider),
      project.templateId,
    );
    final media = project.document.media;
    final content = [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: ShowcardTokens.shadowSoft,
            ),
            child: ProjectPreview(project: project, radius: 24),
          ),
        ),
      ),
      const SizedBox(height: 24),
      SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PROJECT DETAILS',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 12),
            _DetailRow('Name', project.title),
            if (project.subtitle.isNotEmpty)
              _DetailRow('Subtitle', project.subtitle),
            _DetailRow('Category', project.category.label),
            _DetailRow('Template', template.name),
            _DetailRow('Status', project.isSaved ? 'Saved' : 'Draft'),
            _DetailRow('Updated', _formatDate(project.updatedAt)),
            if (media != null) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              Text(
                'SOURCE MEDIA',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 12),
              _DetailRow('Title', media.title),
              if (media.subtitle.isNotEmpty)
                _DetailRow('Artist / Creator', media.subtitle),
              _DetailRow('Type', media.displayType),
              if (media.year.isNotEmpty) _DetailRow('Year', media.year),
              if (media.genres.isNotEmpty) _DetailRow('Genres', media.genres),
              if (media.provider.isNotEmpty)
                _DetailRow('Provider', media.provider),
              if (media.overview.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  media.overview,
                  style: ShowcardType.body.copyWith(
                    color: ShowcardTokens.muted,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
      SurfaceCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.tune_rounded,
              color: Theme.of(context).colorScheme.primary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Open the studio',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Edit template text, palette and type. Add free-position text, image and shape layers on the canvas. Export the finished card as PNG, JPEG or MP4.',
                    style: ShowcardType.body.copyWith(
                      color: ShowcardTokens.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          FilledButton.icon(
            onPressed: () =>
                context.push('/library/project/${project.id}/edit'),
            icon: const Icon(Icons.dashboard_customize_outlined, size: 18),
            label: const Text('Open studio'),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              await actions.setSaved(project, saved: !project.isSaved);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      project.isSaved
                          ? 'Moved back to drafts.'
                          : 'Saved to your library.',
                    ),
                  ),
                );
              }
            },
            icon: Icon(
              project.isSaved
                  ? Icons.remove_done_rounded
                  : Icons.bookmark_add_outlined,
              size: 18,
            ),
            label: Text(project.isSaved ? 'Move to drafts' : 'Save to library'),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              final name = await showRenameProjectDialog(
                context,
                project.title,
              );
              if (name != null && name.isNotEmpty) {
                await actions.rename(project, name);
              }
            },
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Rename'),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              final copy = await actions.duplicate(project.id);
              if (copy != null && context.mounted) {
                context.pushReplacement('/library/project/${copy.id}');
              }
            },
            icon: const Icon(Icons.copy_all_outlined, size: 18),
            label: const Text('Duplicate'),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: ShowcardTokens.danger),
            onPressed: () async {
              final ok = await confirmDeleteProject(context, project.title);
              if (ok) {
                await actions.delete(project.id);
                if (context.mounted) context.go('/library');
              }
            },
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Delete'),
          ),
        ],
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 880;
        if (wide) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ShowcardTokens.maxContentWidth,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(32, 12, 32, 40),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Column(children: content.take(1).toList()),
                    ),
                    const SizedBox(width: 36),
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: content.skip(1).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
          children: content,
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';
    return '${date.day} ${months[date.month - 1]} ${date.year}, $hour:$minute $period';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 116,
            child: Text(
              label,
              style: const TextStyle(color: ShowcardTokens.muted, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
