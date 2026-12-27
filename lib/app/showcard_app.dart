import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/settings/application/settings_providers.dart';
import '../shared/theme/showcard_theme.dart';
import 'router.dart';

class ShowcardApp extends ConsumerWidget {
  const ShowcardApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = ref.watch(accentColorProvider);
    return MaterialApp.router(
      title: 'Showcard',
      debugShowCheckedModeBanner: false,
      theme: ShowcardTheme.dark(accent: accent),
      darkTheme: ShowcardTheme.dark(accent: accent),
      themeMode: ThemeMode.dark,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
