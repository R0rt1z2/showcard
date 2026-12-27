import '../../../core/models/app_settings.dart';
import '../domain/settings_repository.dart';

class MemorySettingsRepository implements SettingsRepository {
  MemorySettingsRepository({
    AppSettings? settings,
    ExperimentalSettings? experimental,
  }) : _settings = settings ?? AppSettings.defaults,
       _experimental = experimental ?? ExperimentalSettings.defaults;

  AppSettings _settings;
  ExperimentalSettings _experimental;
  final Map<String, String> _values = {};

  @override
  Future<AppSettings> loadSettings() async => _settings;

  @override
  Future<void> saveSettings(AppSettings settings) async => _settings = settings;

  @override
  Future<ExperimentalSettings> loadExperimental() async => _experimental;

  @override
  Future<void> saveExperimental(ExperimentalSettings settings) async =>
      _experimental = settings;

  @override
  Future<String?> readValue(String key) async => _values[key];

  @override
  Future<void> writeValue(String key, String value) async =>
      _values[key] = value;
}
