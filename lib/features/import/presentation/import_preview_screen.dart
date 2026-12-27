import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/media_item.dart';
import '../../../shared/theme/showcard_tokens.dart';
import '../../../shared/widgets/artwork.dart';
import '../../../shared/widgets/status_view.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../templates/application/template_actions.dart';
import '../../templates/data/template_catalog.dart';
import '../../templates/domain/template_definition.dart';
import '../../templates/presentation/template_preview.dart';
import '../../templates/presentation/template_picker_sheet.dart';
import '../application/link_import_service.dart';
import '../domain/detected_link.dart';
import '../domain/link_detector.dart';

class ImportPreviewScreen extends ConsumerStatefulWidget {
  const ImportPreviewScreen({required this.initialUrl, super.key});
  final String initialUrl;

  @override
  ConsumerState<ImportPreviewScreen> createState() =>
      _ImportPreviewScreenState();
}

class _ImportPreviewScreenState extends ConsumerState<ImportPreviewScreen> {
  late final TextEditingController _controller;
  DetectedLink? _detected;
  MediaItem? _item;
  TemplateDefinition? _template;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialUrl);
    _detected = detectLink(widget.initialUrl);
    if (widget.initialUrl.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _resolve());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _resolve() async {
    final raw = _controller.text.trim();
    FocusScope.of(context).unfocus();
    final detected = detectLink(raw);
    setState(() {
      _detected = detected;
      _error = null;
      if (raw.isEmpty) {
        _error = 'Paste a link to import.';
        return;
      }
      _loading = true;
    });
    if (raw.isEmpty) return;
    try {
      final item = await ref.read(linkImportServiceProvider).resolve(raw);
      if (!mounted) return;
      final category = item.category;
      final templates = TemplateCatalog.forCategory(category);
      setState(() {
        _item = item;
        _template = templates.isEmpty
            ? TemplateCatalog.byId('minimal')
            : templates.first;
        _loading = false;
      });
    } on LinkImportException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'The link could not be imported. Check your connection and try again.';
      });
    }
  }

  Future<void> _pickTemplate() async {
    final item = _item;
    if (item == null) return;
    final selected = await showTemplatePicker(
      context,
      category: item.category,
      media: item,
      heading: item.title,
    );
    if (selected != null && mounted) setState(() => _template = selected);
  }

  void _surprise() {
    final item = _item;
    if (item == null) return;
    setState(() => _template = randomTemplateFor(item.category));
  }

  Future<void> _create() async {
    final item = _item;
    final template = _template;
    if (item == null || template == null) return;
    final project = await createProjectFromTemplate(
      ref,
      template: template,
      media: item,
    );
    if (!mounted) return;
    context.pushReplacement('/library/project/${project.id}');
  }

  void _openInDiscover() {
    final item = _item;
    if (item == null) return;
    context.go('/discover/${item.category.slug}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import from link'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 48),
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onChanged: (value) {
                        final detected = detectLink(value);
                        if (detected != _detected) {
                          setState(() => _detected = detected);
                        }
                      },
                      onSubmitted: (_) => _resolve(),
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.go,
                      decoration: const InputDecoration(
                        hintText: 'Paste a link',
                        prefixIcon: Icon(Icons.link_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _loading ? null : _resolve,
                    child: const Text('Import'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_detected != null) ...[
                _DetectedChip(detected: _detected!),
                const SizedBox(height: 4),
              ],
              const Text(
                'Works with Spotify, Apple Music, Deezer, YouTube, SoundCloud, TMDB, IGDB and any web page.',
                style: ShowcardType.bodySmall,
              ),
              const SizedBox(height: 20),
              if (_loading)
                const LoadingState(message: 'Reading the link…')
              else if (_error != null)
                ErrorState(
                  message: _error!,
                  onRetry: _resolve,
                  retryLabel: 'Try again',
                )
              else if (_item == null)
                EmptyState(
                  icon: Icons.link_rounded,
                  title: 'Paste a link to start',
                  message: 'Showcard reads the title, artwork and details, then shows a card preview. You can change the template before you save it.',
                  action: FilledButton(
                    onPressed: () => context.go('/'),
                    child: const Text('Back to home'),
                  ),
                )
              else
                _PreviewBody(
                  item: _item!,
                  template: _template ?? TemplateCatalog.byId('minimal'),
                  onPickTemplate: _pickTemplate,
                  onSurprise: _surprise,
                  onCreate: _create,
                  onDiscover: _openInDiscover,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewBody extends StatelessWidget {
  const _PreviewBody({
    required this.item,
    required this.template,
    required this.onPickTemplate,
    required this.onSurprise,
    required this.onCreate,
    required this.onDiscover,
  });

  final MediaItem item;
  final TemplateDefinition template;
  final VoidCallback onPickTemplate;
  final VoidCallback onSurprise;
  final VoidCallback onCreate;
  final VoidCallback onDiscover;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: ShowcardTokens.shadowSoft,
              ),
              child: TemplatePreview(
                template: template,
                media: item,
                radius: 24,
                animate: false,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            template.name.toUpperCase(),
            style: ShowcardType.eyebrow.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Center(
          child: Text(
            template.family.label,
            style: const TextStyle(color: ShowcardTokens.muted, fontSize: 12),
          ),
        ),
        const SizedBox(height: 18),
        SurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Artwork(
                      url: item.artworkUrl,
                      width: 58,
                      height: 58,
                      fallbackIcon: Icons.image_outlined,
                      fallbackLabel: item.title,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        if (item.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            item.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: ShowcardTokens.muted,
                              fontSize: 14,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          [
                            item.displayType,
                            item.category.label,
                            if (item.year.isNotEmpty) item.year,
                          ].join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ShowcardTokens.muted,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (item.overview.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  item.overview,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: ShowcardType.body.copyWith(
                    color: ShowcardTokens.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: onCreate,
          icon: const Icon(Icons.bookmark_add_outlined, size: 18),
          label: const Text('Create card as draft'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPickTemplate,
                icon: const Icon(Icons.grid_view_rounded, size: 18),
                label: const Text('Change template'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onSurprise,
                icon: const Icon(Icons.casino_outlined, size: 18),
                label: const Text('Surprise me'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton.icon(
            onPressed: onDiscover,
            icon: const Icon(Icons.travel_explore_rounded, size: 18),
            label: Text(
              'Not the right match? Search in ${item.category.label}',
            ),
          ),
        ),
      ],
    );
  }
}

class _DetectedChip extends StatelessWidget {
  const _DetectedChip({required this.detected});
  final DetectedLink detected;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final unknown = detected.provider == LinkProvider.unknown;
    final color = unknown ? ShowcardTokens.muted : accent;
    return Row(
      children: [
        Icon(
          unknown ? Icons.public_rounded : Icons.check_circle_outline_rounded,
          size: 15,
          color: color,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            unknown ? 'Web link' : 'Detected: ${detected.description}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
