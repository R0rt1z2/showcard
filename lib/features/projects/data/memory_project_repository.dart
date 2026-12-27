import 'dart:async';

import '../../../core/models/project.dart';
import '../domain/project_repository.dart';
import 'drift_project_repository.dart' show newProjectId;

class MemoryProjectRepository implements ProjectRepository {
  MemoryProjectRepository([Iterable<Project> seed = const []]) {
    for (final project in seed) {
      _projects[project.id] = project;
    }
  }

  final Map<String, Project> _projects = {};
  final StreamController<List<Project>> _controller =
      StreamController.broadcast();

  List<Project> get _sorted {
    final list = _projects.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  void _emit() {
    if (!_controller.isClosed) _controller.add(_sorted);
  }

  @override
  Stream<List<Project>> watchAll() async* {
    yield _sorted;
    yield* _controller.stream;
  }

  @override
  Future<Project?> findById(String id) async => _projects[id];

  @override
  Future<void> upsert(Project project) async {
    _projects[project.id] = project;
    _emit();
  }

  @override
  Future<void> delete(String id) async {
    _projects.remove(id);
    _emit();
  }

  @override
  Future<Project?> duplicate(String id) async {
    final source = _projects[id];
    if (source == null) return null;
    final now = DateTime.now();
    final copy = source.copyWith(
      id: newProjectId(),
      title: '${source.title} copy',
      isDraft: true,
      isSaved: false,
      createdAt: now,
      updatedAt: now,
    );
    await upsert(copy);
    return copy;
  }
}
