import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/showcard_app.dart';
import 'app/startup_splash.dart';
import 'core/config/app_config.dart';
import 'core/data/local/app_database.dart';
import 'core/data/local/database_provider.dart';
import 'features/projects/application/project_providers.dart';
import 'features/projects/data/memory_project_repository.dart';
import 'features/settings/application/settings_providers.dart';
import 'features/settings/data/memory_settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  runApp(const StartupSplash());
  await AppConfig.load();
  if (kIsWeb) {
    runApp(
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
    return;
  }
  final database = AppDatabase();
  runApp(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(database)],
      child: const ShowcardApp(),
    ),
  );
}
