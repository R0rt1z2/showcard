import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/models/media_item.dart';
import '../core/services/haptics.dart';
import '../features/templates/application/template_actions.dart';
import '../features/templates/presentation/template_picker_sheet.dart';
import '../shared/theme/showcard_tokens.dart';
import '../shared/widgets/brand.dart';
import '../shared/widgets/surface_card.dart';

class ShellDestination {
  const ShellDestination(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const shellDestinations = [
  ShellDestination('Home', Icons.home_outlined, Icons.home_rounded),
  ShellDestination('Discover', Icons.explore_outlined, Icons.explore_rounded),
  ShellDestination(
    'Library',
    Icons.collections_bookmark_outlined,
    Icons.collections_bookmark_rounded,
  ),
  ShellDestination('Settings', Icons.tune_outlined, Icons.tune_rounded),
];

class AppShell extends ConsumerWidget {
  const AppShell({required this.shell, super.key});
  final StatefulNavigationShell shell;

  void _go(int index) {
    Haptics.tap();
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  Future<void> _createCard(BuildContext context, WidgetRef ref) async {
    final template = await showTemplatePicker(
      context,
      category: MediaCategory.blankStudio,
      heading: 'New card',
    );
    if (template == null || !context.mounted) return;
    final project = await createProjectFromTemplate(ref, template: template);
    if (!context.mounted) return;
    context.push('/library/project/${project.id}/edit');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = GoRouterState.of(context).uri.path;
    final hideNav = path.endsWith('/edit') || path == '/import';
    if (hideNav) {
      return Scaffold(backgroundColor: ShowcardTokens.canvas, body: shell);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 960;
        if (wide) {
          return Scaffold(
            backgroundColor: ShowcardTokens.canvas,
            body: Row(
              children: [
                _SideRail(
                  currentIndex: shell.currentIndex,
                  onSelect: _go,
                  onCreate: () => _createCard(context, ref),
                ),
                Expanded(child: shell),
              ],
            ),
          );
        }
        return Scaffold(
          backgroundColor: ShowcardTokens.canvas,
          extendBody: true,
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              Positioned.fill(child: shell),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _FloatingNav(
                  currentIndex: shell.currentIndex,
                  onSelect: _go,
                ),
              ),
              Positioned(
                right: 24,
                bottom: 136,
                child: _PrimaryCircleButton(
                  icon: Icons.add_rounded,
                  tooltip: 'New card',
                  onTap: () => _createCard(context, ref),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FloatingNav extends StatelessWidget {
  const _FloatingNav({required this.currentIndex, required this.onSelect});
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ShowcardTokens.panel.withValues(alpha: 0.96),
            border: Border.all(color: ShowcardTokens.line),
            borderRadius: BorderRadius.circular(28),
          ),
          child: SizedBox(
            height: 76,
            child: Row(
              children: [
                for (var i = 0; i < shellDestinations.length; i++)
                  Expanded(
                    child: _FloatingDestination(
                      destination: shellDestinations[i],
                      selected: i == currentIndex,
                      onTap: () => onSelect(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingDestination extends StatelessWidget {
  const _FloatingDestination({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final ShellDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: AnimatedContainer(
              duration: ShowcardTokens.durMedium,
              curve: ShowcardTokens.curve,
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.13)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? destination.selectedIcon : destination.icon,
                    size: 23,
                    color: selected
                        ? ShowcardTokens.text
                        : ShowcardTokens.muted,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected
                          ? ShowcardTokens.text
                          : ShowcardTokens.muted,
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryCircleButton extends StatelessWidget {
  const _PrimaryCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 56,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: PressableScale(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: ShowcardTokens.text,
            boxShadow: ShowcardTokens.shadowSoft,
          ),
          child: Icon(icon, color: ShowcardTokens.accentInk, size: size * 0.42),
        ),
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.currentIndex,
    required this.onSelect,
    required this.onCreate,
  });
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      decoration: BoxDecoration(
        color: ShowcardTokens.canvas,
        border: Border(right: BorderSide(color: ShowcardTokens.line)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const SizedBox(height: 22),
            const Tooltip(
              message: 'Showcard 2.0',
              child: ShowcardBrand(size: 36, markOnly: true),
            ),
            const SizedBox(height: 34),
            for (var i = 0; i < shellDestinations.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RailItem(
                  destination: shellDestinations[i],
                  selected: i == currentIndex,
                  onTap: () => onSelect(i),
                ),
              ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: _PrimaryCircleButton(
                icon: Icons.add_rounded,
                tooltip: 'New card',
                size: 52,
                onTap: onCreate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });
  final ShellDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: destination.label,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: AnimatedContainer(
            duration: ShowcardTokens.durMedium,
            curve: ShowcardTokens.curve,
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? ShowcardTokens.panel : Colors.transparent,
              border: Border.all(
                color: selected
                    ? ShowcardTokens.lineStrong
                    : Colors.transparent,
              ),
            ),
            child: Icon(
              selected ? destination.selectedIcon : destination.icon,
              size: 21,
              color: selected ? ShowcardTokens.text : ShowcardTokens.muted,
            ),
          ),
        ),
      ),
    );
  }
}
