import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/app/showcard_app.dart';
import 'package:showcard/features/projects/application/project_providers.dart';
import 'package:showcard/features/projects/data/memory_project_repository.dart';
import 'package:showcard/features/settings/application/settings_providers.dart';
import 'package:showcard/features/settings/data/memory_settings_repository.dart';

void main() {
  testWidgets('home exposes the primary creation entry points', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectRepositoryProvider.overrideWithValue(
            MemoryProjectRepository(),
          ),
          settingsRepositoryProvider.overrideWithValue(
            MemorySettingsRepository(),
          ),
        ],
        child: const ShowcardApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Create a card'), findsOneWidget);
    expect(find.text('IMPORT FROM LINK'), findsOneWidget);
    expect(find.byTooltip('Templates'), findsOneWidget);
    expect(find.text('Start with'), findsNothing);
    expect(find.text('Recent projects'), findsNothing);
    expect(find.text('Featured templates'), findsNothing);
  });
}
