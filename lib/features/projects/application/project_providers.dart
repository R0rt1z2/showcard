import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/local/database_provider.dart';
import '../../../core/models/media_item.dart';
import '../../../core/models/project.dart';
import '../data/drift_project_repository.dart';
import '../domain/project_repository.dart';

final projectRepositoryProvider = Provider<ProjectRepository>(
  (ref) => DriftProjectRepository(ref.watch(appDatabaseProvider)),
);

final projectsProvider = StreamProvider<List<Project>>(
  (ref) => ref.watch(projectRepositoryProvider).watchAll(),
);

final recentProjectsProvider = Provider<List<Project>>((ref) {
  final projects = ref.watch(projectsProvider).valueOrNull ?? const <Project>[];
  return projects.take(6).toList();
});

final savedProjectsProvider = Provider<List<Project>>((ref) {
  final projects = ref.watch(projectsProvider).valueOrNull ?? const <Project>[];
  return projects.where((p) => p.isSaved).toList();
});

final draftsProvider = Provider<List<Project>>((ref) {
  final projects = ref.watch(projectsProvider).valueOrNull ?? const <Project>[];
  return projects.where((p) => p.isDraft && !p.isSaved).toList();
});

final projectByIdProvider = FutureProvider.family<Project?, String>((
  ref,
  id,
) async {
  ref.watch(projectsProvider);
  return ref.watch(projectRepositoryProvider).findById(id);
});

class ProjectActions {
  ProjectActions(this._ref);
  final Ref _ref;

  ProjectRepository get _repo => _ref.read(projectRepositoryProvider);

  Future<Project> create({
    required String title,
    String subtitle = '',
    required MediaCategory category,
    required String templateId,
    MediaItem? media,
    String? thumbnailUrl,
    Map<String, String> text = const {},
  }) async {
    final now = DateTime.now();
    final project = Project(
      id: newProjectId(),
      title: title.trim().isEmpty ? 'Untitled card' : title.trim(),
      subtitle: subtitle.trim(),
      category: category,
      templateId: templateId,
      thumbnailUrl: thumbnailUrl ?? media?.artworkUrl,
      isDraft: true,
      isSaved: false,
      createdAt: now,
      updatedAt: now,
      document: ProjectDocument(
        media: media,
        templateId: templateId,
        text: {
          'title': title.trim().isEmpty ? 'Untitled card' : title.trim(),
          if (subtitle.trim().isNotEmpty) 'subtitle': subtitle.trim(),
          ...text,
        },
      ),
    );
    await _repo.upsert(project);
    return project;
  }

  Future<void> rename(Project project, String title) async {
    final clean = title.trim();
    if (clean.isEmpty) return;
    await _repo.upsert(
      project.copyWith(
        title: clean,
        updatedAt: DateTime.now(),
        document: ProjectDocument(
          media: project.document.media,
          templateId: project.document.templateId,
          canvas: project.document.canvas,
          text: {...project.document.text, 'title': clean},
        ),
      ),
    );
  }

  Future<void> setSaved(Project project, {required bool saved}) async {
    await _repo.upsert(
      project.copyWith(
        isSaved: saved,
        isDraft: !saved,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<Project> saveEdit(
    Project project, {
    required ProjectDocument document,
    String? title,
    String? subtitle,
    String? templateId,
  }) async {
    final next = project.copyWith(
      title: title?.trim().isNotEmpty == true ? title!.trim() : project.title,
      subtitle: subtitle?.trim() ?? project.subtitle,
      templateId: templateId ?? project.templateId,
      updatedAt: DateTime.now(),
      document: document,
    );
    await _repo.upsert(next);
    return next;
  }

  Future<void> delete(String id) => _repo.delete(id);

  Future<Project?> duplicate(String id) => _repo.duplicate(id);
}

final projectActionsProvider = Provider<ProjectActions>(ProjectActions.new);
