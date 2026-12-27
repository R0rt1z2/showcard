import '../../../core/models/app_settings.dart';

abstract interface class SettingsRepository {
  Future<AppSettings> loadSettings();
  Future<void> saveSettings(AppSettings settings);
  Future<ExperimentalSettings> loadExperimental();
  Future<void> saveExperimental(ExperimentalSettings settings);

  Future<String?> readValue(String key);
  Future<void> writeValue(String key, String value);
}
