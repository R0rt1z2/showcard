import '../../../core/models/project.dart';

abstract interface class ProjectRepository {
  Stream<List<Project>> watchAll();
  Future<Project?> findById(String id);
  Future<void> upsert(Project project);
  Future<void> delete(String id);
  Future<Project?> duplicate(String id);
}
