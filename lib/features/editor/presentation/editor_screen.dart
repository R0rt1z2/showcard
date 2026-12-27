import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/app_settings.dart';
import '../../../core/models/canvas_layer.dart';
import '../../../core/models/card_design.dart';
import '../../../core/models/media_item.dart';
import '../../../core/models/project.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/services/image_pick_service.dart';
import '../../../shared/theme/showcard_tokens.dart';
import '../../../shared/widgets/artwork.dart';
import '../../../shared/widgets/image_ref.dart';
import '../../../shared/widgets/status_view.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../discovery/application/content_providers.dart';
import '../../projects/application/project_providers.dart';
import '../../settings/application/settings_providers.dart';
import '../../templates/application/custom_template_store.dart';
import '../../templates/domain/template_definition.dart';
import '../../templates/presentation/template_preview.dart';
import '../application/export_service.dart';
import '../application/preview_audio_controller.dart';
import '../data/lyrics_service.dart';
import '../data/cover_palette_service.dart';
import '../data/soloud_preview_audio_engine.dart';
import 'color_picker_dialog.dart';
import 'widgets/editor_canvas.dart';
import 'widgets/inspector_panel.dart';
import 'widgets/layers_panel.dart';
import 'widgets/lyrics_picker_sheet.dart';
import 'widgets/preview_audio_bar.dart';

enum _MobilePanel { design, layers, inspector }

class EditorScreen extends ConsumerWidget {
  const EditorScreen({required this.projectId, super.key});
  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(projectByIdProvider(projectId));
    return async.when(
      loading: () => const Scaffold(
        body: Center(child: LoadingState(message: 'Opening the studio…')),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Studio')),
        body: ErrorState(
          message: 'This project could not be opened in the studio.',
          onRetry: () => ref.invalidate(projectByIdProvider(projectId)),
        ),
      ),
      data: (project) {
        if (project == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Studio')),
            body: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Project not found',
              message: 'It may have been deleted from this device.',
              action: FilledButton(
                onPressed: () => context.go('/library'),
                child: const Text('Open library'),
              ),
            ),
          );
        }
        return _EditorBody(key: ValueKey(project.id), project: project);
      },
    );
  }
}

class _EditorBody extends ConsumerStatefulWidget {
  const _EditorBody({required this.project, super.key});
  final Project project;

  @override
  ConsumerState<_EditorBody> createState() => _EditorBodyState();
}

class _EditorBodyState extends ConsumerState<_EditorBody> {
  static const _designTabs = [
    'Content',
    'Ratio',
    'Appearance',
    'Typography',
    'Layout',
    'Roundness',
  ];

  late Project _base;
  late CardDesign _design;
  late String _templateId;
  late List<CanvasLayer> _layers;
  String? _selectedLayerId;
  late final TextEditingController _title;
  late final TextEditingController _subtitle;
  late final TextEditingController _overview;
  late final TextEditingController _lyrics;
  late final TextEditingController _artwork;
  late final PreviewAudioController _audio;
  List<TimedLyricLine> _timedLyrics = const [];
  List<TimedLyricLine> _liveTimedLyrics = const [];
  final GlobalKey _captureKey = GlobalKey();
  final GlobalKey _exportCaptureKey = GlobalKey();
  final _designScrollController = ScrollController();
  final _designTabsController = ScrollController();
  int _designTab = 0;
  bool _dirty = false;
  bool _exporting = false;
  bool _previewMode = false;
  bool _layersMode = false;
  String? _pickedArtwork;
  bool _pickingImage = false;
  double? _exportVinylTurns;
  Future<void>? _coverUpgradeTask;
  _MobilePanel? _mobilePanel = _MobilePanel.design;

  @override
  void initState() {
    super.initState();
    _base = widget.project;
    final document = _base.document;
    _design = readCardDesign(document);
    _templateId = _base.templateId;
    _layers = List.of(readCanvasLayers(document));
    _title = TextEditingController(
      text: _design.title ?? document.text['title'] ?? _base.title,
    );
    _subtitle = TextEditingController(
      text: _design.subtitle ?? document.text['subtitle'] ?? _base.subtitle,
    );
    _overview = TextEditingController(
      text: _design.overview ?? document.media?.overview ?? '',
    );
    _lyrics = TextEditingController(
      text: _design.lyrics ?? document.text['lyrics'] ?? '',
    );
    final initialArtwork = _design.artworkUrl ?? '';
    if (isPickedImageRef(initialArtwork)) {
      _pickedArtwork = initialArtwork;
      _artwork = TextEditingController();
    } else {
      _artwork = TextEditingController(text: initialArtwork);
    }
    for (final controller in [
      _title,
      _subtitle,
      _overview,
      _lyrics,
      _artwork,
    ]) {
      controller.addListener(_markDirty);
    }
    _timedLyrics = LyricsService.alignToPreviewStart(
      LyricsService.decodeTimedLines(_design.syncedLyrics ?? ''),
    );
    _liveTimedLyrics = LyricsService.alignToPreviewStart(
      LyricsService.decodeTimedLines(_design.liveSyncedLyrics ?? ''),
    );
    _audio = PreviewAudioController(
      engine: SoloudPreviewAudioEngine(),
      resolvePreviewUrl: _resolvePreviewUrl,
    );
    _coverUpgradeTask = _upgradeLowResolutionCover();
    unawaited(_applyCoverPalette());
    _title.addListener(_onTrackIdentityChanged);
    _subtitle.addListener(_onTrackIdentityChanged);
  }

  Future<void> _applyCoverPalette({bool force = false}) async {
    final reference = (_design.artworkUrl?.trim().isNotEmpty ?? false)
        ? _design.artworkUrl
        : (_pickedArtwork?.trim().isNotEmpty ?? false)
        ? _pickedArtwork
        : _base.document.media?.artworkUrl;
    final palette = await CoverPaletteService(dio: ref.read(dioProvider))
        .fromReference(reference);
    if (!mounted || palette == null) return;
    if (!force &&
        _design.backgroundColor != null &&
        _design.primaryColor != null) {
      return;
    }
    setState(() {
      _design = _design.copyWith(
        backgroundColor: force || _design.backgroundColor == null
            ? palette.background
            : _design.backgroundColor,
        primaryColor: force || _design.primaryColor == null
            ? palette.accent
            : _design.primaryColor,
      );
      _dirty = true;
    });
  }

  Future<void> _upgradeLowResolutionCover() async {
    final media = _base.document.media;
    if (media?.kind != MediaKind.music || media?.provider != 'lastfm') {
      return;
    }
    final current =
        _design.artworkUrl?.trim() ?? media?.artworkUrl?.trim() ?? '';
    if (current.isEmpty || isPickedImageRef(current)) return;
    final artwork = await ref
        .read(itunesProvider)
        .findArtworkUrl(
          title: _title.text.trim().isEmpty ? media!.title : _title.text.trim(),
          artist: _subtitle.text.trim().isEmpty
              ? media!.subtitle
              : _subtitle.text.trim(),
        );
    if (!mounted || artwork == null || artwork.isEmpty) return;
    if (_design.artworkUrl == null || _design.artworkUrl == media?.artworkUrl) {
      setState(() {
        _design = _design.copyWith(artworkUrl: artwork);
        _dirty = true;
      });
      unawaited(_applyCoverPalette());
    }
  }

  Future<void> _preloadArtworkForExport() async {
    final reference = (_pickedArtwork?.trim().isNotEmpty ?? false)
        ? _pickedArtwork!.trim()
        : (_design.artworkUrl?.trim().isNotEmpty ?? false)
        ? _design.artworkUrl!.trim()
        : _base.document.media?.artworkUrl?.trim();
    if (reference == null) return;
    if (isRemoteImageUrl(reference)) {
      try {
        await precacheImage(
          ResizeImage(NetworkImage(reference), width: 1080),
          context,
        );
      } catch (_) {}
    }
  }

  Future<String?> _resolvePreviewUrl() async {
    final media = _base.document.media;
    if (media == null || media.kind != MediaKind.music) return null;
    final direct = media.previewUrl?.trim() ?? '';
    final title = _title.text.trim().isNotEmpty
        ? _title.text.trim()
        : media.title;
    final artist = _subtitle.text.trim().isNotEmpty
        ? _subtitle.text.trim()
        : media.subtitle;
    final deezer = await ref
        .read(deezerProvider)
        .findPreviewUrl(title: title, artist: artist);
    if (deezer != null && deezer.isNotEmpty) return deezer;
    if (direct.isNotEmpty) return direct;
    return ref
        .read(itunesProvider)
        .findPreviewUrl(title: title, artist: artist);
  }

  void _onTrackIdentityChanged() {
    _audio.resetSource();
  }

  @override
  void dispose() {
    _title.removeListener(_onTrackIdentityChanged);
    _subtitle.removeListener(_onTrackIdentityChanged);
    _audio.dispose();
    for (final controller in [
      _title,
      _subtitle,
      _overview,
      _lyrics,
      _artwork,
    ]) {
      controller.removeListener(_markDirty);
      controller.dispose();
    }
    _designScrollController.dispose();
    _designTabsController.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (!mounted) return;
    setState(() => _dirty = true);
  }

  void _edit(VoidCallback change) {
    setState(() {
      change();
      _dirty = true;
    });
  }

  CanvasLayer? get _selectedLayer {
    for (final layer in _layers) {
      if (layer.id == _selectedLayerId) return layer;
    }
    return null;
  }

  String _nextLayerId(LayerType type) =>
      'layer_${type.name}_${DateTime.now().microsecondsSinceEpoch}';

  void _addLayer(LayerType type, {LayerShape? shape}) {
    final sameType = _layers.where((l) => l.type == type).length;
    var layer = CanvasLayer.create(
      type,
      id: _nextLayerId(type),
      index: sameType,
    );
    if (shape != null) layer = layer.copyWith(shape: shape);
    final offset = (sameType % 4) * 0.05;
    layer = layer.copyWith(x: layer.x + offset, y: layer.y + offset);
    _edit(() {
      _layers = [..._layers, layer];
      _selectedLayerId = layer.id;
      _layersMode = false;
      _mobilePanel = _MobilePanel.inspector;
    });
  }

  Future<void> _pickShape() async {
    final shapes = <(LayerShape, String, IconData)>[
      (LayerShape.rectangle, 'Rectangle', Icons.crop_square_rounded),
      (LayerShape.circle, 'Circle', Icons.circle_outlined),
      (LayerShape.pill, 'Pill', Icons.rounded_corner_rounded),
      (LayerShape.line, 'Line', Icons.horizontal_rule_rounded),
      (LayerShape.gradient, 'Gradient', Icons.gradient_rounded),
    ];
    final picked = await showModalBottomSheet<LayerShape>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add a shape',
                style: ShowcardType.title(sheetContext, size: 18),
              ),
              const SizedBox(height: 4),
              const Text(
                'Shapes sit above the template. Change fill, border and corners after you add one.',
                style: ShowcardType.bodySmall,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (shape, label, icon) in shapes)
                    PressableScale(
                      onTap: () => Navigator.of(sheetContext).pop(shape),
                      child: Container(
                        width: 96,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: ShowcardTokens.raised,
                          borderRadius: BorderRadius.circular(
                            ShowcardTokens.radiusSmall,
                          ),
                          border: Border.all(color: ShowcardTokens.line),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              icon,
                              color: ShowcardTokens.textSoft,
                              size: 22,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              label,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) _addLayer(LayerType.shape, shape: picked);
  }

  void _updateLayer(CanvasLayer updated) {
    _edit(() {
      _layers = [
        for (final layer in _layers)
          if (layer.id == updated.id) updated else layer,
      ];
    });
  }

  void _duplicateLayer(CanvasLayer layer) {
    final copy = layer.copyWith(
      id: _nextLayerId(layer.type),
      name: '${layer.name} copy',
      x: layer.x + 0.04,
      y: layer.y + 0.04,
    );
    _edit(() {
      final index = _layers.indexWhere((l) => l.id == layer.id);
      final next = [..._layers]
        ..insert(index < 0 ? _layers.length : index + 1, copy);
      _layers = next;
      _selectedLayerId = copy.id;
    });
  }

  void _deleteLayer(CanvasLayer layer) {
    _edit(() {
      _layers = [
        for (final l in _layers)
          if (l.id != layer.id) l,
      ];
      if (_selectedLayerId == layer.id) {
        _selectedLayerId = null;
        if (_mobilePanel == _MobilePanel.inspector) _mobilePanel = null;
      }
    });
  }

  void _reorderLayers(int oldDisplayIndex, int newDisplayIndex) {
    final display = _layers.reversed.toList();
    final moved = display.removeAt(oldDisplayIndex);
    display.insert(newDisplayIndex.clamp(0, display.length), moved);
    _edit(() => _layers = display.reversed.toList());
  }

  void _selectLayer(String? id) {
    setState(() {
      _selectedLayerId = id;
      _layersMode = false;
      if (id == null && _mobilePanel == _MobilePanel.inspector) {
        _mobilePanel = null;
      }
    });
  }

  CardDesign _composeDesign() {
    final title = _title.text.trim();
    final subtitle = _subtitle.text.trim();
    final overview = _overview.text.trim();
    final lyrics = _lyrics.text.trim();
    final artwork = (_pickedArtwork ?? _artwork.text).trim();
    return CardDesign(
      title: title.isEmpty ? null : title,
      subtitle: subtitle.isEmpty ? null : subtitle,
      overview: overview.isEmpty ? null : overview,
      lyrics: lyrics.isEmpty ? null : lyrics,
      syncedLyrics: _timedLyrics.isEmpty
          ? null
          : LyricsService.encodeTimedLines(_timedLyrics),
      liveSyncedLyrics: _liveTimedLyrics.isEmpty
          ? null
          : LyricsService.encodeTimedLines(_liveTimedLyrics),
      artworkUrl: artwork.isEmpty ? null : artwork,
      primaryColor: _design.primaryColor,
      secondaryColor: _design.secondaryColor,
      backgroundColor: _design.backgroundColor,
      textColor: _design.textColor,
      useGradientText: _design.useGradientText,
      gradientStart: _design.gradientStart,
      gradientEnd: _design.gradientEnd,
      font: _design.font,
      textScale: _design.textScale,
      letterSpacing: _design.letterSpacing,
      textCase: _design.textCase,
      aspectRatio: _design.aspectRatio,
      cornerRadius: _design.cornerRadius,
      artworkZoom: _design.artworkZoom,
      backgroundType: _design.backgroundType,
      backgroundBlur: _design.backgroundBlur,
      backgroundZoom: _design.backgroundZoom,
      backgroundOpacity: _design.backgroundOpacity,
      solidColor: _design.solidColor,
      bgGradientStart: _design.bgGradientStart,
      bgGradientEnd: _design.bgGradientEnd,
      titleSize: _design.titleSize,
      subtitleSize: _design.subtitleSize,
      categorySize: _design.categorySize,
      genresSize: _design.genresSize,
      descSize: _design.descSize,
      textPosition: _design.textPosition,
      textAlign: _design.textAlign,
      showDescription: _design.showDescription,
      showCategoryLine: _design.showCategoryLine,
      frameHeight: _design.frameHeight,
      posterScale: _design.posterScale,
      posterX: _design.posterX,
      posterY: _design.posterY,
      posterCorner: _design.posterCorner,
      windowCorner: _design.windowCorner,
      applyFontToAll: _design.applyFontToAll,
      vinylSpin: _design.vinylSpin,
      vinylTonearm: _design.vinylTonearm,
      cdShowDisc: _design.cdShowDisc,
      cdShowSpine: _design.cdShowSpine,
      cdSpin: _design.cdSpin,
      vinylRecordColor: _design.vinylRecordColor,
      vinylLabelColor: _design.vinylLabelColor,
      vinylLabelImageUrl: _design.vinylLabelImageUrl,
      cdDiscImageUrl: _design.cdDiscImageUrl,
    );
  }

  Future<void> _save({bool exit = false}) async {
    final design = _composeDesign();
    final title = _title.text.trim().isEmpty
        ? (_base.document.media?.title ?? _base.title)
        : _title.text.trim();
    final subtitle = _subtitle.text.trim();
    final lyrics = _lyrics.text.trim();
    final text = Map<String, String>.from(_base.document.text)
      ..['title'] = title
      ..['subtitle'] = subtitle;
    if (lyrics.isEmpty) {
      text.remove('lyrics');
    } else {
      text['lyrics'] = lyrics;
    }
    final document = ProjectDocument(
      media: _base.document.media,
      templateId: _templateId,
      canvas: {
        ..._base.document.canvas,
        'design': design.toJson(),
        'layers': encodeCanvasLayers(_layers),
      },
      text: text,
    );
    final saved = await ref
        .read(projectActionsProvider)
        .saveEdit(
          _base,
          document: document,
          title: title,
          subtitle: subtitle,
          templateId: _templateId,
        );
    if (!mounted) return;
    setState(() {
      _base = saved;
      _design = readCardDesign(saved.document);
      _dirty = false;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Card saved.')));
    if (exit) _leave();
  }

  void _leave() {
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/library/project/${_base.id}');
    }
  }

  Future<void> _handleBack() async {
    if (!_dirty) {
      _leave();
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Unsaved changes'),
        content: const Text(
          'Save this card before you leave, or discard the changes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('discard'),
            child: const Text('DISCARD'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop('save'),
            child: const Text('Save & exit'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'save') {
      await _save(exit: true);
    } else if (choice == 'discard') {
      _leave();
    }
  }

  Future<void> _export() async {
    final defaultFormat = ref.read(appSettingsProvider).defaultExportFormat;
    final canExportMp4 = _base.document.media?.kind == MediaKind.music;
    final formats = <ExportFormat>[
      if (defaultFormat != ExportFormat.mp4 || canExportMp4) defaultFormat,
      ...ExportFormat.values.where(
        (format) =>
            format != defaultFormat &&
            (!kIsWeb || format != ExportFormat.mp4) &&
            (format != ExportFormat.mp4 || canExportMp4),
      ),
    ];
    final template = resolveTemplate(
      ref.read(allTemplatesProvider),
      _templateId,
    );
    final isAnimated =
        template.layout == TemplateLayout.vinylExperience &&
            _design.vinylSpin ||
        template.layout == TemplateLayout.cdJewelCase && _design.cdSpin;
    final animateVinyl = isAnimated;
    final format = await showModalBottomSheet<ExportFormat>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            children: [
              Text(
                'Export card',
                style: ShowcardType.title(sheetContext, size: 19),
              ),
              const SizedBox(height: 4),
              const Text(
                'On Android the card goes to your gallery in Pictures/Showcard. On desktop you choose where to save it, and in a browser it downloads to your device.',
                style: ShowcardType.bodySmall,
              ),
              const SizedBox(height: 14),
              for (final option in formats)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SurfaceCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    color: ShowcardTokens.raised,
                    onTap: () => Navigator.of(sheetContext).pop(option),
                    child: Row(
                      children: [
                        Icon(
                          option == defaultFormat
                              ? Icons.check_circle_rounded
                              : Icons.image_outlined,
                          size: 19,
                          color: option == defaultFormat
                              ? Theme.of(sheetContext).colorScheme.primary
                              : ShowcardTokens.textSoft,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    option.label,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                      color: ShowcardTokens.text,
                                    ),
                                  ),
                                  if (option == defaultFormat) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: Border.all(
                                          color: ShowcardTokens.line,
                                        ),
                                      ),
                                      child: const Text(
                                        'Default',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: ShowcardTokens.textSoft,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                option == ExportFormat.mp4
                                    ? '30-second preview · 1080p · audio optional'
                                    : '2160 px wide',
                                style: ShowcardType.bodySmall.copyWith(
                                  fontSize: 13,
                                ),
                              ),
                            ],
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
    );
    if (format == null || !mounted) return;
    var includeAudio = false;
    if (format == ExportFormat.mp4) {
      final audioChoice = await showModalBottomSheet<bool>(
        context: context,
        useRootNavigator: true,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'MP4 soundtrack',
                  style: ShowcardType.title(sheetContext, size: 19),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choose whether the 30-second catalog preview is included.',
                  style: ShowcardType.bodySmall,
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  icon: const Icon(Icons.volume_up_outlined),
                  label: const Text('Export with audio'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                  icon: const Icon(Icons.volume_off_outlined),
                  label: const Text('Export silent'),
                ),
              ],
            ),
          ),
        ),
      );
      if (audioChoice == null || !mounted) return;
      includeAudio = audioChoice;
    }
    await _coverUpgradeTask;
    await _preloadArtworkForExport();
    if (!mounted) return;
    final previewUrl = includeAudio ? await _audio.resolvePreviewUrl() : null;
    if (includeAudio && (previewUrl == null || previewUrl.isEmpty)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'MP4 export needs an available 30-second music preview.',
            ),
          ),
        );
      }
      return;
    }
    setState(() {
      _exporting = true;
      _previewMode = true;
      _selectedLayerId = null;
      if (isAnimated) _exportVinylTurns = 0;
    });
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    await _preloadArtworkForExport();
    await WidgetsBinding.instance.endOfFrame;
    try {
      final result = await ref
          .read(exportServiceProvider)
          .exportToUser(
            _exportCaptureKey,
            baseName: _base.title,
            format: format,
            frameDriver: format == ExportFormat.mp4 && animateVinyl
                ? (rotationProgress) async {
                    if (!mounted) return;
                    setState(() => _exportVinylTurns = rotationProgress);
                  }
                : null,
            audioUrl: previewUrl,
            includeAudio: includeAudio,
            videoFrames: ExportService.videoFrameCount,
            videoWidth: 1080,
            videoFps: ExportService.videoFramesPerSecond,
          );
      if (!mounted) return;
      if (result == null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Export cancelled.')));
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved ${result.width}×${result.height} ${format.label} to ${result.destination}',
          ),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('Export failed: $error\n$stackTrace');
      if (!mounted) return;
      final message = switch (error) {
        UnsupportedError(:final message) =>
          message ?? 'This export format is not available.',
        StateError(:final message) => message,
        _ => 'Export failed: $error',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() {
          _exporting = false;
          _exportVinylTurns = null;
        });
      }
    }
  }

  Future<void> _pickTemplate(MediaItem? media) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.84,
        maxChildSize: 0.94,
        builder: (context, controller) => Consumer(
          builder: (context, sheetRef, _) {
            final templates = sheetRef.watch(allTemplatesProvider);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 4, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Change template',
                              style: ShowcardType.title(context, size: 19),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Layers stay on top of the new template.',
                              style: ShowcardType.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 64),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 200,
                          mainAxisSpacing: 18,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.66,
                        ),
                    itemCount: templates.length,
                    itemBuilder: (context, index) {
                      final template = templates[index];
                      final selected = template.id == _templateId;
                      return PressableScale(
                        onTap: () =>
                            Navigator.of(sheetContext).pop(template.id),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  TemplatePreview(
                                    template: template,
                                    media: media,
                                    radius: 14,
                                    animate: false,
                                  ),
                                  if (selected)
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              template.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              template.family.label,
                              style: const TextStyle(
                                color: ShowcardTokens.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
    if (picked == null || picked == _templateId) return;
    _edit(() => _templateId = picked);
  }

  void _resetDesign() {
    final media = _base.document.media;
    setState(() {
      _design = const CardDesign();
      _templateId = _base.templateId;
      _title.text = media?.title ?? _base.title;
      _subtitle.text = media?.subtitle ?? _base.subtitle;
      _overview.text = media?.overview ?? '';
      _lyrics.text = _base.document.text['lyrics'] ?? '';
      _timedLyrics = const [];
      _liveTimedLyrics = const [];
      _pickedArtwork = null;
      _artwork.text = '';
      _dirty = true;
      _designTab = 0;
    });
    _audio.resetSource();
    _audio.stop();
  }

  void _clearPickedArtwork() {
    if (_pickedArtwork == null) return;
    setState(() {
      _pickedArtwork = null;
      _dirty = true;
    });
  }

  Future<void> _fetchLyrics() async {
    final track = _title.text.trim();
    if (track.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a song title first, then fetch its lyrics.'),
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    List<TimedLyricLine>? timedSelection;
    List<TimedLyricLine>? fullTimedSelection;
    final lyrics = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (sheetContext) => LyricsPickerSheet(
        service: ref.read(lyricsServiceProvider),
        trackName: track,
        artistName: _subtitle.text.trim(),
        onTimedSelection: (lines) => timedSelection = lines,
        onTimedFullSelection: (lines) => fullTimedSelection = lines,
      ),
    );
    if (lyrics == null || !mounted) return;
    final aligned = LyricsService.alignToPreviewStart(
      timedSelection ?? const [],
    );
    setState(() {
      _lyrics.text = lyrics;
      _timedLyrics = aligned;
      _liveTimedLyrics = LyricsService.alignToPreviewStart(
        fullTimedSelection ?? const [],
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          aligned.isNotEmpty
              ? 'Synced lyrics added. Play the preview to follow along.'
              : 'Lyrics added. You can edit the lines anytime.',
        ),
      ),
    );
  }

  Future<void> _pickArtwork() async {
    if (_pickingImage) return;
    setState(() => _pickingImage = true);
    try {
      final ref = await pickImageReference();
      if (!mounted) return;
      if (ref == null) return;
      setState(() {
        _pickedArtwork = ref;
        _artwork.clear();
        _dirty = true;
      });
      unawaited(_applyCoverPalette(force: true));
    } catch (error) {
      debugPrint('Artwork pick failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the image picker.')),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  void _clearLayers() {
    if (_layers.isEmpty) return;
    _edit(() {
      _layers = [];
      _selectedLayerId = null;
      _mobilePanel = null;
    });
  }

  Widget _designTabBody(
    TemplateDefinition template,
    List<TemplateDefinition> templates,
    MediaItem? media,
  ) {
    return switch (_designTab) {
      0 => _contentTab(),
      1 => _ratioTab(template),
      2 => _appearanceTab(template, media),
      3 => _typeTab(),
      4 => _layoutTab(template),
      _ => _roundnessTab(),
    };
  }

  Widget _designPanel(
    TemplateDefinition template,
    List<TemplateDefinition> templates,
    MediaItem? media,
  ) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 54,
            child: SingleChildScrollView(
              controller: _designTabsController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: Row(
                children: [
                  for (var i = 0; i < _designTabs.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    _PanelTab(
                      label: _designTabs[i],
                      selected: _designTab == i,
                      onTap: () => setState(() => _designTab = i),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: Scrollbar(
              controller: _designScrollController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _designScrollController,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                child: _designTabBody(template, templates, media),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _layersPanel(MediaItem? media) => LayersPanel(
    layers: _layers,
    selectedId: _selectedLayerId,
    onSelect: (id) {
      setState(() {
        _selectedLayerId = id;
        _layersMode = false;
        _mobilePanel = id == null ? null : _MobilePanel.inspector;
      });
    },
    onToggleVisible: (layer) =>
        _updateLayer(layer.copyWith(visible: !layer.visible)),
    onToggleLock: (layer) =>
        _updateLayer(layer.copyWith(locked: !layer.locked)),
    onRename: (layer, name) => _updateLayer(layer.copyWith(name: name)),
    onDuplicate: _duplicateLayer,
    onDelete: _deleteLayer,
    onReorder: _reorderLayers,
    onAdd: (type) {
      if (type == LayerType.shape) {
        _pickShape();
      } else {
        _addLayer(type);
      }
    },
  );

  Widget _layerPanel(CanvasLayer layer) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
    child: LayerInspector(
      layer: layer,
      onChanged: _updateLayer,
      onDuplicate: () => _duplicateLayer(layer),
      onDelete: () => _deleteLayer(layer),
    ),
  );

  void _onTool(ToolAction action, MediaItem? media) {
    switch (action) {
      case ToolAction.select:
        setState(() {
          _previewMode = false;
          _selectedLayerId = null;
          _layersMode = false;
          _mobilePanel = null;
        });
      case ToolAction.text:
        _addLayer(LayerType.text);
      case ToolAction.image:
        _addLayer(LayerType.image);
      case ToolAction.shape:
        _pickShape();
      case ToolAction.layers:
        setState(() {
          _previewMode = false;
          if (MediaQuery.sizeOf(context).width >= 1000) {
            _layersMode = true;
            _selectedLayerId = null;
          } else {
            _mobilePanel = _mobilePanel == _MobilePanel.layers
                ? null
                : _MobilePanel.layers;
          }
        });
      case ToolAction.design:
        setState(() {
          _previewMode = false;
          _selectedLayerId = null;
          _layersMode = false;
          _mobilePanel = _mobilePanel == _MobilePanel.design
              ? null
              : _MobilePanel.design;
        });
      case ToolAction.edit:
        setState(
          () => _mobilePanel = _mobilePanel == _MobilePanel.inspector
              ? null
              : _MobilePanel.inspector,
        );
      case ToolAction.preview:
        setState(() {
          _previewMode = !_previewMode;
          _selectedLayerId = null;
          _mobilePanel = null;
        });
    }
  }

  Widget _ratioTab(TemplateDefinition template) {
    const ratios = <String, double>{
      '9:16': 9 / 16,
      '3:4': 0.75,
      '4:5': 0.8,
      '1:1': 1.0,
      '16:9': 16 / 9,
    };
    final currentAspect = _design.aspectRatio ?? template.aspectRatio;
    final matchesPreset = ratios.values.any(
      (v) => (v - currentAspect).abs() < 0.01,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('Card ratio'),
        InspectorChoice<double?>(
          options: [
            (null, 'Template'),
            for (final entry in ratios.entries) (entry.value, entry.key),
          ],
          selected: _design.aspectRatio == null || !matchesPreset
              ? null
              : _design.aspectRatio,
          onSelected: (value) => _edit(
            () => _design = value == null
                ? _design.copyWith(clearAspectRatio: true)
                : _design.copyWith(aspectRatio: value),
          ),
        ),
        const SizedBox(height: 14),
        InspectorSlider(
          label: 'Artwork zoom',
          value: _design.artworkZoom,
          min: CardDesign.minArtworkZoom,
          max: CardDesign.maxArtworkZoom,
          display: '${_design.artworkZoom.toStringAsFixed(2)}×',
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(artworkZoom: v)),
        ),
        const SizedBox(height: 10),
        const Text(
          'Pick a fixed ratio or keep the ratio of the chosen template. The preview updates at once.',
          style: ShowcardType.bodySmall,
        ),
      ],
    );
  }

  Widget _appearanceTab(TemplateDefinition template, MediaItem? media) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TEMPLATE', style: ShowcardType.eyebrow),
                  const SizedBox(height: 2),
                  Text(
                    template.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ShowcardType.title(context, size: 16),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickTemplate(media),
              icon: const Icon(Icons.swap_horiz_rounded, size: 16),
              label: const Text('Change'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _sectionLabel('Background'),
        InspectorChoice<CardBackgroundType>(
          options: const [
            (CardBackgroundType.template, 'Template'),
            (CardBackgroundType.blur, 'Blur art'),
            (CardBackgroundType.solid, 'Solid'),
            (CardBackgroundType.gradient, 'Gradient'),
          ],
          selected: _design.backgroundType,
          onSelected: (v) =>
              _edit(() => _design = _design.copyWith(backgroundType: v)),
        ),
        const SizedBox(height: 10),
        if (_design.backgroundType == CardBackgroundType.blur) ...[
          InspectorSlider(
            label: 'Blur',
            value: _design.backgroundBlur,
            min: 0,
            max: 60,
            display: _design.backgroundBlur.round().toString(),
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(backgroundBlur: v)),
          ),
          InspectorSlider(
            label: 'Zoom',
            value: _design.backgroundZoom,
            min: 1,
            max: 2.5,
            display: '${_design.backgroundZoom.toStringAsFixed(2)}×',
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(backgroundZoom: v)),
          ),
        ],
        if (_design.backgroundType == CardBackgroundType.solid) ...[
          InspectorColorField(
            label: 'Solid color',
            value: _design.solidColor,
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(solidColor: v)),
          ),
        ],
        if (_design.backgroundType == CardBackgroundType.gradient) ...[
          InspectorColorField(
            label: 'Gradient start',
            value: _design.bgGradientStart,
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(bgGradientStart: v)),
          ),
          InspectorColorField(
            label: 'Gradient end',
            value: _design.bgGradientEnd,
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(bgGradientEnd: v)),
          ),
        ],
        if (_design.backgroundType != CardBackgroundType.template)
          InspectorSlider(
            label: 'Background opacity',
            value: _design.backgroundOpacity,
            min: 0,
            max: 1,
            display: '${(_design.backgroundOpacity * 100).round()}%',
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(backgroundOpacity: v)),
          ),
        const SizedBox(height: 12),
        _sectionLabel('Palette'),
        OutlinedButton.icon(
          onPressed: () => _applyCoverPalette(force: true),
          icon: const Icon(Icons.colorize_outlined, size: 17),
          label: const Text('Use colors from cover art'),
        ),
        const SizedBox(height: 8),
        InspectorColorField(
          label: 'Background',
          value: _design.backgroundColor ?? template.backgroundColor,
          subtitle: _design.backgroundColor == null
              ? 'Template ${hexForColor(template.backgroundColor)}'
              : null,
          onReset: _design.backgroundColor == null
              ? null
              : () => _edit(
                  () => _design = _design.copyWith(
                    backgroundColor: template.backgroundColor,
                  ),
                ),
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(backgroundColor: v)),
        ),
        InspectorColorField(
          label: 'Primary accent',
          value: _design.primaryColor ?? template.primaryColor,
          subtitle: _design.primaryColor == null
              ? 'Template ${hexForColor(template.primaryColor)}'
              : null,
          onReset: _design.primaryColor == null
              ? null
              : () => _edit(
                  () => _design = _design.copyWith(
                    primaryColor: template.primaryColor,
                  ),
                ),
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(primaryColor: v)),
        ),
        InspectorColorField(
          label: 'Secondary accent',
          value: _design.secondaryColor ?? template.secondaryColor,
          subtitle: _design.secondaryColor == null
              ? 'Template ${hexForColor(template.secondaryColor)}'
              : null,
          onReset: _design.secondaryColor == null
              ? null
              : () => _edit(
                  () => _design = _design.copyWith(
                    secondaryColor: template.secondaryColor,
                  ),
                ),
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(secondaryColor: v)),
        ),
        InspectorColorField(
          label: 'Text',
          value: _design.textColor ?? 0xFFFFFFFF,
          subtitle: _design.textColor == null ? 'Template default' : null,
          onReset: _design.textColor == null
              ? null
              : () => _edit(
                  () => _design = _design.copyWith(textColor: 0xFFFFFFFF),
                ),
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(textColor: v)),
        ),
        const SizedBox(height: 12),
        InspectorSwitch(
          label: 'Gradient title',
          subtitle: 'Blend two colors across the headline',
          value: _design.useGradientText,
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(useGradientText: v)),
        ),
        if (_design.useGradientText) ...[
          InspectorColorField(
            label: 'Gradient start',
            value: _design.gradientStart,
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(gradientStart: v)),
          ),
          InspectorColorField(
            label: 'Gradient end',
            value: _design.gradientEnd,
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(gradientEnd: v)),
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _resetDesign,
            icon: const Icon(Icons.restart_alt_rounded, size: 16),
            label: const Text('RESET TEMPLATE DESIGN'),
          ),
        ),
      ],
    );
  }

  Widget _layoutTab(TemplateDefinition template) {
    final options = _templateOptions(template);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (options != null) ...[
          _sectionLabel('${template.name} options'),
          options,
          const SizedBox(height: 16),
        ],
        _sectionLabel('Text block'),
        InspectorChoice<CardTextPosition>(
          options: const [
            (CardTextPosition.top, 'Top'),
            (CardTextPosition.middle, 'Middle'),
            (CardTextPosition.bottom, 'Bottom'),
          ],
          selected: _design.textPosition,
          onSelected: (v) =>
              _edit(() => _design = _design.copyWith(textPosition: v)),
        ),
        const SizedBox(height: 8),
        InspectorChoice<CardTextAlign>(
          options: const [
            (CardTextAlign.left, 'Left'),
            (CardTextAlign.center, 'Center'),
            (CardTextAlign.right, 'Right'),
          ],
          selected: _design.textAlign,
          onSelected: (v) =>
              _edit(() => _design = _design.copyWith(textAlign: v)),
        ),
        InspectorSwitch(
          label: 'Show description',
          subtitle: 'Add the overview below the genres',
          value: _design.showDescription,
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(showDescription: v)),
        ),
        InspectorSwitch(
          label: 'Category line',
          subtitle: 'Thin line beside the category label',
          value: _design.showCategoryLine,
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(showCategoryLine: v)),
        ),
        const SizedBox(height: 12),
        _sectionLabel('Poster frame'),
        InspectorSlider(
          label: 'Frame height',
          value: _design.frameHeight,
          min: 140,
          max: 520,
          display: '${_design.frameHeight.round()}',
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(frameHeight: v)),
        ),
        InspectorSlider(
          label: 'Poster scale',
          value: _design.posterScale,
          min: 0.8,
          max: 2.5,
          display: '${_design.posterScale.toStringAsFixed(2)}×',
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(posterScale: v)),
        ),
        InspectorSlider(
          label: 'Poster shift X',
          value: _design.posterX,
          min: -150,
          max: 150,
          display: '${_design.posterX.round()}',
          onChanged: (v) => _edit(() => _design = _design.copyWith(posterX: v)),
        ),
        InspectorSlider(
          label: 'Poster shift Y',
          value: _design.posterY,
          min: -150,
          max: 150,
          display: '${_design.posterY.round()}',
          onChanged: (v) => _edit(() => _design = _design.copyWith(posterY: v)),
        ),
        const SizedBox(height: 10),
        const Text(
          'Background, text position, frame and roundness apply to every template. Non-classic templates keep their own composition for palette-independent details.',
          style: ShowcardType.bodySmall,
        ),
      ],
    );
  }

  Widget? _templateOptions(TemplateDefinition template) {
    return switch (template.layout) {
      TemplateLayout.vinylExperience => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InspectorSwitch(
            label: 'Spin record',
            subtitle: 'Live preview and MP4 export',
            value: _design.vinylSpin,
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(vinylSpin: v)),
          ),
          InspectorSwitch(
            label: 'Show tonearm',
            subtitle: 'Pickup arm resting on the grooves',
            value: _design.vinylTonearm,
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(vinylTonearm: v)),
          ),
          const SizedBox(height: 6),
          InspectorColorField(
            label: 'Record body',
            value:
                _design.vinylRecordColor ?? CardDesign.defaultVinylRecordColor,
            subtitle: _design.vinylRecordColor == null
                ? 'Classic black vinyl'
                : null,
            onReset: _design.vinylRecordColor == null
                ? null
                : () => _edit(
                    () =>
                        _design = _design.copyWith(clearVinylRecordColor: true),
                  ),
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(vinylRecordColor: v)),
          ),
          InspectorColorField(
            label: 'Center label',
            value: _design.vinylLabelColor ?? CardDesign.defaultVinylLabelColor,
            subtitle: _design.vinylLabelColor == null
                ? 'Primary accent blend'
                : null,
            onReset: _design.vinylLabelColor == null
                ? null
                : () => _edit(
                    () =>
                        _design = _design.copyWith(clearVinylLabelColor: true),
                  ),
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(vinylLabelColor: v)),
          ),
          _imageOption(
            label: 'Center label image',
            value: _design.vinylLabelImageUrl,
            onChanged: (v) => _edit(
              () => _design = _design.copyWith(
                vinylLabelImageUrl: v,
                clearVinylLabelImageUrl: v == null,
              ),
            ),
            onClear: () => _edit(
              () => _design = _design.copyWith(clearVinylLabelImageUrl: true),
            ),
          ),
        ],
      ),
      TemplateLayout.cdJewelCase => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InspectorSwitch(
            label: 'Show CD',
            subtitle: 'Disc sliding out beside the jewel case',
            value: _design.cdShowDisc,
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(cdShowDisc: v)),
          ),
          InspectorSwitch(
            label: 'Show spine',
            subtitle: 'Vertical title strip on the case',
            value: _design.cdShowSpine,
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(cdShowSpine: v)),
          ),
          InspectorSwitch(
            label: 'Spin CD',
            subtitle: 'Live preview and MP4 export',
            value: _design.cdSpin,
            onChanged: (v) =>
                _edit(() => _design = _design.copyWith(cdSpin: v)),
          ),
          _imageOption(
            label: 'CD face image',
            value: _design.cdDiscImageUrl,
            onChanged: (v) => _edit(
              () => _design = _design.copyWith(
                cdDiscImageUrl: v,
                clearCdDiscImageUrl: v == null,
              ),
            ),
            onClear: () => _edit(
              () => _design = _design.copyWith(clearCdDiscImageUrl: true),
            ),
          ),
        ],
      ),
      _ => null,
    };
  }

  Widget _imageOption({
    required String label,
    required String? value,
    required ValueChanged<String?> onChanged,
    required VoidCallback onClear,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                Text(
                  value == null || value.isEmpty
                      ? 'No image'
                      : 'Custom image set',
                  style: ShowcardType.mono.copyWith(
                    fontSize: 11.5,
                    color: ShowcardTokens.muted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Choose image',
            onPressed: _pickingImage ? null : () => _pickImageOption(onChanged),
            icon: _pickingImage
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.photo_library_outlined, size: 19),
            visualDensity: VisualDensity.compact,
          ),
          if (value != null && value.isNotEmpty)
            IconButton(
              tooltip: 'Clear',
              onPressed: onClear,
              icon: const Icon(Icons.close_rounded, size: 19),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }

  Future<void> _pickImageOption(ValueChanged<String?> onChanged) async {
    if (_pickingImage) return;
    setState(() => _pickingImage = true);
    try {
      final ref = await pickImageReference();
      if (!mounted) return;
      if (ref != null) onChanged(ref);
    } catch (error) {
      debugPrint('Image pick failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the image picker.')),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  Widget _roundnessTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('Corners'),
        InspectorSlider(
          label: 'Card corner',
          value: _design.cornerRadius ?? 18,
          min: CardDesign.minCornerRadius,
          max: CardDesign.maxCornerRadius,
          divisions: 24,
          display: '${(_design.cornerRadius ?? 18).round()}',
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(cornerRadius: v)),
        ),
        InspectorSlider(
          label: 'Window corner',
          value: _design.windowCorner,
          min: 0,
          max: 80,
          display: '${_design.windowCorner.round()}',
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(windowCorner: v)),
        ),
        InspectorSlider(
          label: 'Poster corner',
          value: _design.posterCorner,
          min: 0,
          max: 80,
          display: '${_design.posterCorner.round()}',
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(posterCorner: v)),
        ),
        const SizedBox(height: 10),
        const Text(
          'Card corner clips the whole card. Window and poster corners shape the Classic Card frame.',
          style: ShowcardType.bodySmall,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final templates = ref.watch(allTemplatesProvider);
    final template = resolveTemplate(templates, _templateId);
    final media = _base.document.media;
    final design = _composeDesign();
    final selected = _selectedLayer;

    Widget buildCanvas(GlobalKey captureKey, {double? vinylTurns}) =>
        AnimatedBuilder(
          animation: _audio,
          builder: (context, _) {
            final audioState = _audio.state;
            return EditorCanvas(
              template: template,
              design: design,
              layers: _layers,
              selectedLayerId: _previewMode ? null : _selectedLayerId,
              captureKey: captureKey,
              media: media,
              title: design.title ?? media?.title ?? template.name,
              subtitle: design.subtitle ?? media?.subtitle ?? '',
              lines: template.id == 'lyrics-card' ? _lines() : null,
              previewMode: _previewMode,
              exportQuality: captureKey == _exportCaptureKey,
              vinylTurns: vinylTurns,
              audioBands: audioState.bands,
              audioLive: audioState.isPlaying && audioState.spectrumLive,
              audioUnavailable: audioState.isUnavailable || audioState.hasError,
              audioPlaying: audioState.isPlaying,
              audioPosition: audioState.position,
              audioProgress: audioState.progress,
              timedLyrics: _timedLyrics,
              liveTimedLyrics: _liveTimedLyrics,
              onSelect: _selectLayer,
              onLayerChanged: _updateLayer,
            );
          },
        );
    final canvas = buildCanvas(_captureKey);
    final exportCanvas = buildCanvas(
      _exportCaptureKey,
      vinylTurns: _exportVinylTurns,
    );
    final showPreviewAudio =
        media?.kind == MediaKind.music || _timedLyrics.isNotEmpty;
    final audioBar = showPreviewAudio
        ? AnimatedBuilder(
            animation: _audio,
            builder: (context, _) => PreviewAudioBar(
              state: _audio.state,
              hasTimedLyrics: _timedLyrics.isNotEmpty,
              onPlayPause: () => _audio.toggle(),
              onSeek: (position) => _audio.seek(position),
            ),
          )
        : null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _handleBack,
          ),
          titleSpacing: 4,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _base.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${template.name} · ${_dirty ? 'Unsaved changes' : 'Saved'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _dirty
                      ? Theme.of(context).colorScheme.primary
                      : ShowcardTokens.muted,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: _previewMode ? 'Back to editing' : 'Preview',
              icon: Icon(
                _previewMode ? Icons.edit_outlined : Icons.visibility_outlined,
              ),
              onPressed: () => _onTool(ToolAction.preview, media),
            ),
            IconButton(
              tooltip: 'Export card',
              icon: const Icon(Icons.download_rounded),
              onPressed: _exporting ? null : _export,
            ),
            PopupMenuButton<String>(
              tooltip: 'More',
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (value) => switch (value) {
                'reset' => _resetDesign(),
                'layers' => _clearLayers(),
                _ => _pickTemplate(media),
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'template',
                  height: 42,
                  child: Text('Change template'),
                ),
                const PopupMenuItem(
                  value: 'reset',
                  height: 42,
                  child: Text('Reset template design'),
                ),
                PopupMenuItem(
                  value: 'layers',
                  height: 42,
                  enabled: _layers.isNotEmpty,
                  child: Text('Clear all layers (${_layers.length})'),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 2, right: 6),
              child: FilledButton.icon(
                onPressed: _exporting ? null : () => _save(exit: true),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
                icon: _exporting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded, size: 17),
                label: const Text('Save'),
              ),
            ),
          ],
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1000;
            final workspace = wide
                ? _wideWorkspace(
                    canvas,
                    template,
                    templates,
                    media,
                    selected,
                    audioBar,
                  )
                : _mobileWorkspace(
                    canvas,
                    template,
                    templates,
                    media,
                    selected,
                    constraints,
                    audioBar,
                  );
            return Stack(
              children: [
                Positioned.fill(child: workspace),
                if (_exporting)
                  Positioned(
                    left: -10000,
                    top: 0,
                    child: SizedBox(
                      width: 380,
                      height:
                          380 / (design.aspectRatio ?? template.aspectRatio),
                      child: exportCanvas,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<String>? _lines() {
    final lyrics = _lyrics.text.trim();
    if (lyrics.isNotEmpty) {
      return lyrics
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
    }
    return null;
  }

  Widget _wideWorkspace(
    Widget canvas,
    TemplateDefinition template,
    List<TemplateDefinition> templates,
    MediaItem? media,
    CanvasLayer? selected,
    Widget? audioBar,
  ) {
    Widget panel;
    if (_layersMode && selected == null) {
      panel = _layersPanel(media);
    } else if (selected != null) {
      panel = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _layerPanel(selected)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: OutlinedButton.icon(
              onPressed: () => setState(() => _selectedLayerId = null),
              icon: const Icon(Icons.dashboard_customize_outlined, size: 16),
              label: const Text('Canvas & template design'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
            ),
          ),
        ],
      );
    } else {
      panel = _designPanel(template, templates, media);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ToolRail(
          active: _selectedLayerId != null
              ? ToolAction.select
              : (_layersMode ? ToolAction.layers : ToolAction.design),
          previewMode: _previewMode,
          layerCount: _layers.length,
          onAction: (action) => _onTool(action, media),
        ),
        Expanded(
          child: Column(
            children: [
              Expanded(child: canvas),
              ?audioBar,
            ],
          ),
        ),
        Container(
          width: 348,
          decoration: const BoxDecoration(
            color: ShowcardTokens.panel,
            border: Border(left: BorderSide(color: ShowcardTokens.line)),
          ),
          child: panel,
        ),
      ],
    );
  }

  Widget _mobileWorkspace(
    Widget canvas,
    TemplateDefinition template,
    List<TemplateDefinition> templates,
    MediaItem? media,
    CanvasLayer? selected,
    BoxConstraints constraints,
    Widget? audioBar,
  ) {
    if (_previewMode) {
      return Column(
        children: [
          Expanded(child: canvas),
          ?audioBar,
        ],
      );
    }
    final activePanel = _mobilePanel ?? _MobilePanel.design;
    final panel = switch (activePanel) {
      _MobilePanel.design => _designPanel(template, templates, media),
      _MobilePanel.layers => _layersPanel(media),
      _MobilePanel.inspector =>
        selected == null
            ? _designPanel(template, templates, media)
            : _layerPanel(selected),
    };
    return Column(
      children: [
        Expanded(
          flex: 4,
          child: Column(
            children: [
              Expanded(child: canvas),
              ?audioBar,
            ],
          ),
        ),
        if (selected != null && activePanel != _MobilePanel.inspector)
          _SelectionBar(
            layer: selected,
            onEdit: () => _onTool(ToolAction.edit, media),
            onDuplicate: () => _duplicateLayer(selected),
            onDelete: () => _deleteLayer(selected),
            onDeselect: () => _selectLayer(null),
            editing: false,
          ),
        Expanded(
          flex: 5,
          child: Container(
            decoration: const BoxDecoration(
              color: ShowcardTokens.panel,
              border: Border(top: BorderSide(color: ShowcardTokens.line)),
            ),
            child: panel,
          ),
        ),
        _MobileToolbar(
          active: activePanel == _MobilePanel.layers
              ? ToolAction.layers
              : activePanel == _MobilePanel.inspector
              ? ToolAction.edit
              : ToolAction.design,
          layerCount: _layers.length,
          onAction: (action) => _onTool(action, media),
        ),
      ],
    );
  }
}

enum ToolAction { select, text, image, shape, layers, design, edit, preview }

class _ToolRail extends StatelessWidget {
  const _ToolRail({
    required this.active,
    required this.previewMode,
    required this.layerCount,
    required this.onAction,
  });

  final ToolAction active;
  final bool previewMode;
  final int layerCount;
  final ValueChanged<ToolAction> onAction;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    Widget item(ToolAction action, IconData icon, String label, {int? badge}) {
      final selected = active == action;
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Tooltip(
          message: label,
          child: PressableScale(
            onTap: () => onAction(action),
            child: AnimatedContainer(
              duration: ShowcardTokens.durFast,
              width: 56,
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: selected
                    ? accent.withValues(alpha: 0.13)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(ShowcardTokens.radiusSmall),
                border: Border.all(
                  color: selected
                      ? accent.withValues(alpha: 0.35)
                      : Colors.transparent,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(
                        icon,
                        size: 20,
                        color: selected ? accent : ShowcardTokens.muted,
                      ),
                      if (badge != null && badge > 0)
                        Positioned(
                          right: -9,
                          top: -6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: ShowcardTokens.elevated,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$badge',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: selected ? accent : ShowcardTokens.muted,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? ShowcardTokens.text
                          : ShowcardTokens.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 72,
      decoration: const BoxDecoration(
        color: ShowcardTokens.panel,
        border: Border(right: BorderSide(color: ShowcardTokens.line)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            item(
              ToolAction.design,
              Icons.dashboard_customize_outlined,
              'Canvas',
            ),
            const _RailDivider(),
            item(ToolAction.text, Icons.title_rounded, 'Text'),
            item(ToolAction.image, Icons.image_outlined, 'Image'),
            item(ToolAction.shape, Icons.crop_square_rounded, 'Shape'),
            item(
              ToolAction.layers,
              Icons.layers_outlined,
              'Layers',
              badge: layerCount,
            ),
            const _RailDivider(),
            item(
              ToolAction.preview,
              previewMode ? Icons.edit_outlined : Icons.visibility_outlined,
              previewMode ? 'Edit' : 'Preview',
            ),
          ],
        ),
      ),
    );
  }
}

class _RailDivider extends StatelessWidget {
  const _RailDivider();

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 1,
    margin: const EdgeInsets.symmetric(vertical: 8),
    color: ShowcardTokens.line,
  );
}

class _MobileToolbar extends StatelessWidget {
  const _MobileToolbar({
    required this.active,
    required this.layerCount,
    required this.onAction,
  });
  final ToolAction? active;
  final int layerCount;
  final ValueChanged<ToolAction> onAction;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    Widget item(ToolAction action, IconData icon, String label, {int? badge}) {
      final selected = active == action;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusSmall),
          onTap: () => onAction(action),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedContainer(
                      duration: ShowcardTokens.durFast,
                      width: 42,
                      height: 28,
                      decoration: BoxDecoration(
                        color: selected
                            ? accent.withValues(alpha: 0.16)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Icon(
                        icon,
                        size: 19,
                        color: selected ? accent : ShowcardTokens.textSoft,
                      ),
                    ),
                    if (badge != null && badge > 0)
                      Positioned(
                        right: 2,
                        top: -4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: ShowcardTokens.elevated,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$badge',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: selected ? accent : ShowcardTokens.muted,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? ShowcardTokens.text
                        : ShowcardTokens.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        color: ShowcardTokens.panel,
        border: Border(top: BorderSide(color: ShowcardTokens.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              item(ToolAction.text, Icons.title_rounded, 'Text'),
              item(ToolAction.image, Icons.image_outlined, 'Image'),
              item(ToolAction.shape, Icons.crop_square_rounded, 'Shape'),
              item(
                ToolAction.layers,
                Icons.layers_outlined,
                'Layers',
                badge: layerCount,
              ),
              item(
                ToolAction.design,
                Icons.dashboard_customize_outlined,
                'Canvas',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.layer,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
    required this.onDeselect,
    required this.editing,
  });

  final CanvasLayer layer;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final VoidCallback onDeselect;
  final bool editing;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      height: 46,
      decoration: const BoxDecoration(
        color: ShowcardTokens.panel,
        border: Border(top: BorderSide(color: ShowcardTokens.line)),
      ),
      padding: const EdgeInsets.only(left: 12, right: 4),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              layer.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ),
          TextButton(
            onPressed: onEdit,
            child: Text(editing ? 'CLOSE' : 'EDIT'),
          ),
          IconButton(
            tooltip: 'Duplicate layer',
            icon: const Icon(
              Icons.copy_all_outlined,
              size: 17,
              color: ShowcardTokens.textSoft,
            ),
            onPressed: onDuplicate,
          ),
          IconButton(
            tooltip: 'Delete layer',
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: ShowcardTokens.danger,
            ),
            onPressed: onDelete,
          ),
          IconButton(
            tooltip: 'Deselect',
            icon: const Icon(
              Icons.close_rounded,
              size: 17,
              color: ShowcardTokens.muted,
            ),
            onPressed: onDeselect,
          ),
        ],
      ),
    );
  }
}

class _PanelTab extends StatelessWidget {
  const _PanelTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final onAccent = accent.computeLuminance() > 0.55
        ? ShowcardTokens.accentInk
        : ShowcardTokens.text;
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: ShowcardTokens.durFast,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? accent : ShowcardTokens.panel,
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusPill),
          border: Border.all(color: selected ? accent : ShowcardTokens.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? onAccent : ShowcardTokens.textSoft,
          ),
        ),
      ),
    );
  }
}

extension on _EditorBodyState {
  Widget _sectionLabel(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(label.toUpperCase(), style: ShowcardType.eyebrow),
  );

  Widget _contentTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('Template text'),
        TextField(
          controller: _title,
          maxLength: 90,
          decoration: const InputDecoration(
            labelText: 'Title',
            counterText: '',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _subtitle,
          maxLength: 90,
          decoration: const InputDecoration(
            labelText: 'Subtitle / artist',
            counterText: '',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _overview,
          maxLines: 3,
          maxLength: 600,
          decoration: const InputDecoration(
            labelText: 'Overview',
            counterText: '',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _sectionLabel('Lyrics or quote')),
            FilledButton.icon(
              onPressed: _fetchLyrics,
              icon: const Icon(Icons.lyrics_outlined, size: 17),
              label: const Text('Fetch online'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
          ],
        ),
        TextField(
          controller: _lyrics,
          maxLines: 4,
          maxLength: 600,
          onChanged: (_) {
            if (_timedLyrics.isNotEmpty) {
              _edit(() {
                _timedLyrics = const [];
                _liveTimedLyrics = const [];
              });
            }
          },
          decoration: const InputDecoration(
            labelText: 'Lyrics or quote',
            hintText: 'One line per row',
            counterText: '',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Fetch lyrics online by title and artist, then choose the verse or chorus to place on the card. Synced sections follow the 30-second preview from its start; editing the lines turns sync off.',
          style: ShowcardType.bodySmall,
        ),
        const SizedBox(height: 20),
        _sectionLabel('Artwork'),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickingImage ? null : _pickArtwork,
                icon: _pickingImage
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.photo_library_outlined, size: 17),
                label: const Text('Choose image'),
              ),
            ),
            if (_pickedArtwork != null) ...[
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Remove picked image',
                onPressed: _clearPickedArtwork,
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ],
        ),
        if (_pickedArtwork != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Artwork(
                url: _pickedArtwork,
                width: 56,
                height: 56,
                radius: 10,
                fit: BoxFit.cover,
                fadeIn: false,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Picked image. It stays selected even when the URL field is empty.',
                  style: ShowcardType.bodySmall,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        TextField(
          controller: _artwork,
          keyboardType: TextInputType.url,
          onChanged: (_) => _clearPickedArtwork(),
          onSubmitted: (_) => _applyCoverPalette(force: true),
          decoration: const InputDecoration(
            labelText: 'Image URL',
            hintText: 'Or paste a direct image link',
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Pick from your gallery on phones or files on desktop, or paste a direct image link. Leave both empty to use the source media artwork.',
          style: ShowcardType.bodySmall,
        ),
        const SizedBox(height: 4),
        const Text(
          'Text here feeds the template scene. For free-standing text, add a text layer from the toolbar.',
          style: ShowcardType.bodySmall,
        ),
      ],
    );
  }

  Widget _typeTab() {
    Widget fontCard(
      CardFontChoice choice,
      String label,
      String sample,
      String? family,
    ) {
      final selected = _design.font == choice;
      final accent = Theme.of(context).colorScheme.primary;
      return PressableScale(
        onTap: () => _edit(() => _design = _design.copyWith(font: choice)),
        child: AnimatedContainer(
          duration: ShowcardTokens.durFast,
          width: 104,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.11)
                : ShowcardTokens.raised,
            borderRadius: BorderRadius.circular(ShowcardTokens.radiusSmall),
            border: Border.all(
              color: selected ? accent : ShowcardTokens.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sample,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: family,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: selected ? accent : ShowcardTokens.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? ShowcardTokens.text : ShowcardTokens.muted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('Typeface'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            fontCard(CardFontChoice.template, 'Template', 'Aa', null),
            fontCard(CardFontChoice.sans, 'Sans', 'Aa', 'sans-serif'),
            fontCard(CardFontChoice.serif, 'Serif', 'Aa', 'serif'),
            fontCard(CardFontChoice.mono, 'Mono', 'Aa', 'monospace'),
          ],
        ),
        const SizedBox(height: 20),
        _sectionLabel('Scale & spacing'),
        InspectorSlider(
          label: 'Text scale',
          value: _design.textScale,
          min: CardDesign.minTextScale,
          max: CardDesign.maxTextScale,
          divisions: 12,
          display: '${(_design.textScale * 100).round()}%',
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(textScale: v)),
        ),
        InspectorSlider(
          label: 'Letter spacing',
          value: _design.letterSpacing,
          min: CardDesign.minLetterSpacing,
          max: CardDesign.maxLetterSpacing,
          divisions: 24,
          display: _design.letterSpacing.toStringAsFixed(1),
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(letterSpacing: v)),
        ),
        const SizedBox(height: 16),
        _sectionLabel('Case'),
        InspectorChoice<CardTextCase>(
          options: const [
            (CardTextCase.none, 'As typed'),
            (CardTextCase.upper, 'UPPERCASE'),
            (CardTextCase.lower, 'lowercase'),
          ],
          selected: _design.textCase,
          onSelected: (v) =>
              _edit(() => _design = _design.copyWith(textCase: v)),
        ),
        const SizedBox(height: 16),
        _sectionLabel('Sizes'),
        InspectorSlider(
          label: 'Title size',
          value: _design.titleSize,
          min: 12,
          max: 72,
          display: '${_design.titleSize.round()}',
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(titleSize: v)),
        ),
        InspectorSlider(
          label: 'Subtitle size',
          value: _design.subtitleSize,
          min: 8,
          max: 40,
          display: '${_design.subtitleSize.round()}',
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(subtitleSize: v)),
        ),
        InspectorSlider(
          label: 'Category size',
          value: _design.categorySize,
          min: 6,
          max: 24,
          display: '${_design.categorySize.round()}',
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(categorySize: v)),
        ),
        InspectorSlider(
          label: 'Genres size',
          value: _design.genresSize,
          min: 6,
          max: 24,
          display: '${_design.genresSize.round()}',
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(genresSize: v)),
        ),
        InspectorSlider(
          label: 'Description size',
          value: _design.descSize,
          min: 8,
          max: 28,
          display: '${_design.descSize.round()}',
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(descSize: v)),
        ),
        InspectorSwitch(
          label: 'Use typeface for all card text',
          value: _design.applyFontToAll,
          onChanged: (v) =>
              _edit(() => _design = _design.copyWith(applyFontToAll: v)),
        ),
        const SizedBox(height: 12),
        const Text(
          'These controls style the template scene. A selected text layer has its own typeface, size and spacing inside the layer inspector.',
          style: ShowcardType.bodySmall,
        ),
      ],
    );
  }
}
