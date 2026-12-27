import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/app_settings.dart';
import 'package:showcard/core/services/haptics.dart';
import 'package:showcard/features/settings/application/settings_providers.dart';
import 'package:showcard/features/settings/data/memory_settings_repository.dart';
import 'package:showcard/shared/widgets/surface_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final hapticCalls = <MethodCall>[];

  setUp(() {
    hapticCalls.clear();
    Haptics.enabled = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') hapticCalls.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    Haptics.enabled = true;
  });

  test('Haptics respects the enabled flag', () async {
    Haptics.tap();
    await Future<void>.delayed(Duration.zero);
    expect(hapticCalls, hasLength(1));
    expect(hapticCalls.single.arguments, 'HapticFeedbackType.selectionClick');

    Haptics.enabled = false;
    Haptics.tap();
    Haptics.success();
    await Future<void>.delayed(Duration.zero);
    expect(hapticCalls, hasLength(1));

    Haptics.enabled = true;
    Haptics.success();
    await Future<void>.delayed(Duration.zero);
    expect(hapticCalls, hasLength(2));
    expect(hapticCalls.last.arguments, 'HapticFeedbackType.lightImpact');
  });

  testWidgets('PressableScale and SurfaceCard use Haptics', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              PressableScale(
                onTap: () => taps++,
                child: const SizedBox(width: 80, height: 40),
              ),
              SurfaceCard(onTap: () => taps++, child: const Text('Tap card')),
            ],
          ),
        ),
      ),
    );

    Haptics.enabled = false;
    await tester.tap(find.byType(PressableScale));
    await tester.tap(find.text('Tap card'));
    await tester.pump();
    expect(taps, 2);
    expect(hapticCalls, isEmpty);

    Haptics.enabled = true;
    await tester.tap(find.byType(PressableScale));
    await tester.pump();
    expect(hapticCalls, hasLength(1));
    await tester.tap(find.text('Tap card'));
    await tester.pump();
    expect(hapticCalls, hasLength(2));
  });

  test(
    'SettingsController keeps Haptics in sync and persists the toggle',
    () async {
      final repository = MemorySettingsRepository(
        settings: const AppSettings(hapticsEnabled: false),
      );
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      await container.read(settingsControllerProvider.future);
      expect(Haptics.enabled, isFalse);

      await container
          .read(settingsControllerProvider.notifier)
          .change((settings) => settings.copyWith(hapticsEnabled: true));
      expect(Haptics.enabled, isTrue);
      expect((await repository.loadSettings()).hapticsEnabled, isTrue);
    },
  );
}
