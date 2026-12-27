import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/shared/theme/showcard_theme.dart';
import 'package:showcard/shared/theme/showcard_tokens.dart';
import 'package:showcard/shared/widgets/brand.dart';
import 'package:showcard/shared/widgets/status_view.dart';
import 'package:showcard/shared/widgets/surface_card.dart';

void main() {
  testWidgets('PressableScale fires on tap and animates its scale', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ShowcardTheme.dark(),
        home: Scaffold(
          body: Center(
            child: PressableScale(
              onTap: () => taps++,
              child: const Text('Tap me'),
            ),
          ),
        ),
      ),
    );
    final scaleFinder = find.byType(AnimatedScale);
    expect(tester.widget<AnimatedScale>(scaleFinder).scale, 1);

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Tap me')),
    );
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.widget<AnimatedScale>(scaleFinder).scale, lessThan(1));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.widget<AnimatedScale>(scaleFinder).scale, 1);
  });

  testWidgets('ShowcardBrand shows the wordmark and 2.0 version tag', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ShowcardTheme.dark(),
        home: const Scaffold(
          body: Center(child: ShowcardBrand(showVersion: true)),
        ),
      ),
    );
    expect(find.text('showcard'), findsOneWidget);
    expect(find.text('2.0'), findsOneWidget);
    expect(find.byType(ShowcardMark), findsOneWidget);
  });

  testWidgets('SectionHeader renders a tracked label and trailing action', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: ShowcardTheme.dark(),
        home: Scaffold(
          body: SectionHeader(
            'Recent projects',
            trailing: TextButton(
              onPressed: () => tapped = true,
              child: const Text('VIEW ALL'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Recent projects'), findsOneWidget);
    await tester.tap(find.text('VIEW ALL'));
    expect(tapped, isTrue);
  });

  testWidgets('EmptyState shows its message and action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: ShowcardTheme.dark(),
        home: Scaffold(
          body: EmptyState(
            icon: Icons.layers_outlined,
            title: 'No layers yet',
            message: 'Add a layer to start.',
            action: FilledButton(
              onPressed: () => tapped = true,
              child: const Text('Add layer'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('No layers yet'), findsOneWidget);
    await tester.tap(find.text('Add layer'));
    expect(tapped, isTrue);
  });

  test('theme uses the dark Showcard palette, accent and pill geometry', () {
    const accent = Color(0xFFB48CFF);
    final theme = ShowcardTheme.dark(accent: accent);
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, ShowcardTokens.canvas);
    expect(theme.colorScheme.primary, accent);
    expect(theme.colorScheme.surface, ShowcardTokens.canvas);
    expect(theme.textTheme.displayLarge?.fontWeight, FontWeight.w700);
    expect(
      theme.filledButtonTheme.style?.shape?.resolve({}),
      isA<StadiumBorder>(),
    );
    expect(theme.filledButtonTheme.style?.backgroundColor?.resolve({}), accent);
    expect(theme.chipTheme.shape, isA<StadiumBorder>());
    expect(theme.inputDecorationTheme.border, isA<OutlineInputBorder>());
    expect(ShowcardTokens.canvas, const Color(0xFF0D0D0F));
    expect(ShowcardTokens.panel, const Color(0xFF1A1A1E));
    expect(ShowcardTokens.muted, const Color(0xFF8E8E93));
  });
}
