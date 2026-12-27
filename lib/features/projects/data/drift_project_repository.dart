import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import '../../../core/data/local/app_database.dart';
import '../../../core/models/media_item.dart';
import '../../../core/models/project.dart';
import '../domain/project_repository.dart';

class DriftProjectRepository implements ProjectRepository {
  DriftProjectRepository(this._db);
  final AppDatabase _db;

  @override
  Stream<List<Project>> watchAll() {
    final query = _db.select(_db.projectRows)
      ..orderBy([(row) => OrderingTerm.desc(row.updatedAt)]);
    return query.watch().map((rows) => rows.map(_toProject).toList());
  }

  @override
  Future<Project?> findById(String id) async {
    final row = await (_db.select(
      _db.projectRows,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toProject(row);
  }

  @override
  Future<void> upsert(Project project) async {
    await _db.into(_db.projectRows).insertOnConflictUpdate(_toRow(project));
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.projectRows)..where((r) => r.id.equals(id))).go();
  }

  @override
  Future<Project?> duplicate(String id) async {
    final source = await findById(id);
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

  Project _toProject(ProjectRow row) => Project(
    id: row.id,
    title: row.title,
    subtitle: row.subtitle,
    category: MediaCategory.fromName(row.category),
    templateId: row.templateId,
    thumbnailUrl: row.thumbnailUrl,
    isDraft: row.isDraft,
    isSaved: row.isSaved,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    document: ProjectDocument.fromJson(
      Map<String, dynamic>.from(jsonDecode(row.documentJson) as Map),
    ),
  );

  ProjectRowsCompanion _toRow(Project project) => ProjectRowsCompanion(
    id: Value(project.id),
    title: Value(project.title),
    subtitle: Value(project.subtitle),
    category: Value(project.category.name),
    templateId: Value(project.templateId),
    thumbnailUrl: Value(project.thumbnailUrl),
    isDraft: Value(project.isDraft),
    isSaved: Value(project.isSaved),
    documentJson: Value(jsonEncode(project.document.toJson())),
    schemaVersion: Value(ProjectDocument.currentSchemaVersion),
    createdAt: Value(project.createdAt),
    updatedAt: Value(project.updatedAt),
  );
}

final _random = Random();

String newProjectId() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final noise = _random.nextInt(1 << 20).toRadixString(36).padLeft(4, '0');
  return 'p_${time}_$noise';
}
