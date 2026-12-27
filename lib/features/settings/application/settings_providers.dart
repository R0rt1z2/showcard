import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/local/database_provider.dart';
import '../../../core/models/app_settings.dart';
import '../../../core/services/haptics.dart';
import '../data/drift_settings_repository.dart';
import '../domain/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => DriftSettingsRepository(ref.watch(appDatabaseProvider)),
);

class SettingsController extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    final settings = await ref.watch(settingsRepositoryProvider).loadSettings();
    Haptics.enabled = settings.hapticsEnabled;
    return settings;
  }

  Future<void> change(
    AppSettings Function(AppSettings current) transform,
  ) async {
    final current = state.valueOrNull ?? AppSettings.defaults;
    final next = transform(current);
    Haptics.enabled = next.hapticsEnabled;
    state = AsyncData(next);
    await ref.read(settingsRepositoryProvider).saveSettings(next);
  }
}

final settingsControllerProvider =
    AsyncNotifierProvider<SettingsController, AppSettings>(
      SettingsController.new,
    );

final appSettingsProvider = Provider<AppSettings>((ref) {
  return ref.watch(settingsControllerProvider).valueOrNull ??
      AppSettings.defaults;
});

final accentColorProvider = Provider<Color>((ref) {
  return Color(ref.watch(appSettingsProvider).accentColorValue);
});

class ExperimentalController extends AsyncNotifier<ExperimentalSettings> {
  @override
  Future<ExperimentalSettings> build() =>
      ref.watch(settingsRepositoryProvider).loadExperimental();

  void preview(ExperimentalSettings next) {
    state = AsyncData(next);
  }

  Future<void> apply(ExperimentalSettings next) async {
    state = AsyncData(next);
    await ref.read(settingsRepositoryProvider).saveExperimental(next);
  }

  Future<void> reset() async {
    state = const AsyncData(ExperimentalSettings.defaults);
    await ref
        .read(settingsRepositoryProvider)
        .saveExperimental(ExperimentalSettings.defaults);
  }
}

final experimentalControllerProvider =
    AsyncNotifierProvider<ExperimentalController, ExperimentalSettings>(
      ExperimentalController.new,
    );

final experimentalSettingsProvider = Provider<ExperimentalSettings>((ref) {
  return ref.watch(experimentalControllerProvider).valueOrNull ??
      ExperimentalSettings.defaults;
});
