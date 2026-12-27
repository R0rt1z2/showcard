import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/canvas_layer.dart';
import '../../../core/models/card_design.dart';
import '../../../core/models/project.dart';
import '../../editor/presentation/widgets/layer_canvas.dart';
import '../../templates/application/custom_template_store.dart';

class ProjectPreview extends ConsumerWidget {
  const ProjectPreview({required this.project, this.radius = 16, super.key});
  final Project project;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final template = resolveTemplate(
      ref.watch(allTemplatesProvider),
      project.templateId,
    );
    final media = project.document.media;
    final design = readCardDesign(project.document);
    final layers = readCanvasLayers(project.document);
    final lyrics = project.document.text['lyrics'];
    final lines = lyrics == null || lyrics.trim().isEmpty
        ? null
        : lyrics.split('\n');
    return LayerComposition(
      template: template,
      design: design,
      layers: layers,
      media: media,
      title: project.document.text['title'] ?? project.title,
      subtitle: project.document.text['subtitle'] ?? project.subtitle,
      lines: lines,
      radius: radius,
    );
  }
}
