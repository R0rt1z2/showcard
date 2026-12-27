import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/theme/showcard_tokens.dart';
import '../../../shared/widgets/mesh_gradient.dart';
import '../../../shared/widgets/studio_header.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../import/domain/detected_link.dart';
import '../../import/domain/link_detector.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _linkController = TextEditingController();
  DetectedLink? _detected;

  @override
  void dispose() {
    _linkController.dispose();
    super.dispose();
  }

  void _onLinkChanged(String value) {
    final detected = detectLink(value);
    if (detected != _detected) setState(() => _detected = detected);
  }

  void _submitLink() {
    final raw = _linkController.text.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Paste a link from Spotify, Apple Music, Deezer, YouTube, SoundCloud, TMDB or IGDB.',
          ),
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    context.push('/import?url=${Uri.encodeQueryComponent(raw)}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ShowcardTokens.canvas,
      body: StudioBackdrop(
        tint: const [
          ShowcardTokens.coral,
          ShowcardTokens.periwinkle,
          ShowcardTokens.lavender,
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
                  return Column(
                    children: [
                      StudioHeader(
                        title: 'SHOWCARD',
                        horizontalPadding: hPad,
                        actions: [
                          StudioIconButton(
                            icon: Icons.grid_view_rounded,
                            tooltip: 'Templates',
                            onTap: () => context.go('/templates'),
                          ),
                        ],
                      ),
                      Expanded(
                        child: CustomScrollView(
                          slivers: [
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 150),
                              sliver: SliverList.list(
                                children: [
                                  SizedBox(height: wide ? 24 : 14),
                                  _hero(context, wide: wide),
                                  SizedBox(height: wide ? 40 : 28),
                                ],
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

  Widget _hero(BuildContext context, {required bool wide}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MeshGradient(
          radius: ShowcardTokens.radiusXl,
          scrim: true,
          padding: EdgeInsets.all(wide ? 34 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: wide ? 4 : 2),
              Text(
                'Create a card',
                style: ShowcardType.display(wide ? 52 : 36).copyWith(
                  color: ShowcardTokens.text,
                  letterSpacing: wide ? -1.8 : -1.1,
                ),
              ),
              SizedBox(height: wide ? 10 : 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Text(
                  'Paste a link to get started.',
                  style: ShowcardType.body.copyWith(
                    fontSize: wide ? 17 : 15,
                    color: Colors.white.withValues(alpha: 0.9),
                    height: 1.4,
                  ),
                ),
              ),
              SizedBox(height: wide ? 22 : 18),
              _ImportBox(
                controller: _linkController,
                detected: _detected,
                onChanged: _onLinkChanged,
                onSubmit: _submitLink,
              ),
            ],
          ),
        ),
        SizedBox(height: wide ? 16 : 12),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final (i, label) in const [
              'Spotify',
              'Apple Music',
              'Deezer',
              'YouTube',
              'SoundCloud',
              'TMDB',
              'IGDB',
            ].indexed) ...[
              if (i > 0)
                const Text(
                  '·',
                  style: TextStyle(color: ShowcardTokens.faint, fontSize: 13),
                ),
              Text(
                label,
                style: const TextStyle(
                  color: ShowcardTokens.faint,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _ImportBox extends StatelessWidget {
  const _ImportBox({
    required this.controller,
    required this.detected,
    required this.onChanged,
    required this.onSubmit,
  });
  final TextEditingController controller;
  final DetectedLink? detected;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final ink = accent.computeLuminance() > 0.55
        ? ShowcardTokens.accentInk
        : ShowcardTokens.text;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      decoration: BoxDecoration(
        color: ShowcardTokens.panel,
        borderRadius: BorderRadius.circular(ShowcardTokens.radiusLarge),
        border: Border.all(color: ShowcardTokens.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.07),
                  border: Border.all(color: ShowcardTokens.line),
                ),
                child: Icon(Icons.link_rounded, color: accent, size: 15),
              ),
              const SizedBox(width: 10),
              Text(
                'IMPORT FROM LINK',
                style: ShowcardType.eyebrow.copyWith(
                  color: ShowcardTokens.textSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  onSubmitted: (_) => onSubmit(),
                  textInputAction: TextInputAction.go,
                  keyboardType: TextInputType.url,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Paste a link',
                    fillColor: ShowcardTokens.canvas.withValues(alpha: 0.55),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 15,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: 'Import link',
                child: PressableScale(
                  onTap: onSubmit,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 21,
                      color: ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
          AnimatedSize(
            duration: ShowcardTokens.durMedium,
            curve: ShowcardTokens.curve,
            child: detected == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 12, left: 4),
                    child: Row(
                      children: [
                        Icon(
                          detected!.provider == LinkProvider.unknown
                              ? Icons.public_rounded
                              : Icons.check_circle_rounded,
                          size: 14,
                          color: detected!.provider == LinkProvider.unknown
                              ? ShowcardTokens.muted
                              : accent,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            detected!.provider == LinkProvider.unknown
                                ? 'Web link · Showcard will try to read its title'
                                : 'Detected: ${detected!.description}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: detected!.provider == LinkProvider.unknown
                                  ? ShowcardTokens.muted
                                  : accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
