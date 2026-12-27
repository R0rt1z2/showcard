import 'package:drift/drift.dart';

import '../../../core/data/local/app_database.dart';
import '../../../core/models/app_settings.dart';
import '../domain/settings_repository.dart';

class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db);
  final AppDatabase _db;

  static const _settingsKey = 'app_settings_v1';
  static const _experimentalKey = 'experimental_settings_v1';

  Future<String?> _read(String key) async {
    final row = await (_db.select(
      _db.settingRows,
    )..where((r) => r.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> _write(String key, String value) async {
    await _db
        .into(_db.settingRows)
        .insertOnConflictUpdate(
          SettingRowsCompanion(key: Value(key), value: Value(value)),
        );
  }

  @override
  Future<AppSettings> loadSettings() async =>
      AppSettings.decode(await _read(_settingsKey));

  @override
  Future<void> saveSettings(AppSettings settings) =>
      _write(_settingsKey, settings.encode());

  @override
  Future<ExperimentalSettings> loadExperimental() async =>
      ExperimentalSettings.decode(await _read(_experimentalKey));

  @override
  Future<void> saveExperimental(ExperimentalSettings settings) =>
      _write(_experimentalKey, settings.encode());

  @override
  Future<String?> readValue(String key) => _read(key);

  @override
  Future<void> writeValue(String key, String value) => _write(key, value);
}
