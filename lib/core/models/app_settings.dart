import 'dart:convert';

enum NavigationStyle {
  material,
  floating;

  static NavigationStyle fromName(String? value) =>
      value == 'floating' ? NavigationStyle.floating : NavigationStyle.material;
}

enum InterfaceMaterial {
  solid,
  glass;

  static InterfaceMaterial fromName(String? value) =>
      value == 'glass' ? InterfaceMaterial.glass : InterfaceMaterial.solid;
}

enum ExportFormat {
  png,
  jpeg,
  mp4;

  String get label => name == 'jpeg' ? 'JPG' : name.toUpperCase();
  String get extension => name == 'jpeg' ? 'jpg' : name;

  static ExportFormat fromName(String? value) => ExportFormat.values.firstWhere(
    (f) => f.name == value,
    orElse: () => ExportFormat.png,
  );
}

class AccentOption {
  const AccentOption(this.name, this.colorValue);
  final String name;
  final int colorValue;
}

abstract final class AccentPalette {
  static const options = [
    AccentOption('White', 0xFFFFFFFF),
    AccentOption('Coral', 0xFFFF7D6E),
    AccentOption('Periwinkle', 0xFF7C97FF),
    AccentOption('Lavender', 0xFFB48CFF),
    AccentOption('Pink', 0xFFFF7FB8),
  ];
  static const defaultColorValue = 0xFFFFFFFF;
}

class AppSettings {
  const AppSettings({
    this.navigationStyle = NavigationStyle.material,
    this.accentColorValue = AccentPalette.defaultColorValue,
    this.interfaceMaterial = InterfaceMaterial.solid,
    this.defaultExportFormat = ExportFormat.png,
    this.hapticsEnabled = true,
    this.lastFmUsername = '',
    this.listenBrainzUsername = '',
  });

  static const defaults = AppSettings();

  final NavigationStyle navigationStyle;
  final int accentColorValue;
  final InterfaceMaterial interfaceMaterial;
  final ExportFormat defaultExportFormat;
  final bool hapticsEnabled;

  final String lastFmUsername;

  final String listenBrainzUsername;

  AppSettings copyWith({
    NavigationStyle? navigationStyle,
    int? accentColorValue,
    InterfaceMaterial? interfaceMaterial,
    ExportFormat? defaultExportFormat,
    bool? hapticsEnabled,
    String? lastFmUsername,
    String? listenBrainzUsername,
  }) => AppSettings(
    navigationStyle: navigationStyle ?? this.navigationStyle,
    accentColorValue: accentColorValue ?? this.accentColorValue,
    interfaceMaterial: interfaceMaterial ?? this.interfaceMaterial,
    defaultExportFormat: defaultExportFormat ?? this.defaultExportFormat,
    hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    lastFmUsername: lastFmUsername ?? this.lastFmUsername,
    listenBrainzUsername: listenBrainzUsername ?? this.listenBrainzUsername,
  );

  Map<String, dynamic> toJson() => {
    'navigationStyle': navigationStyle.name,
    'accentColorValue': accentColorValue,
    'interfaceMaterial': interfaceMaterial.name,
    'defaultExportFormat': defaultExportFormat.name,
    'hapticsEnabled': hapticsEnabled,
    'lastFmUsername': lastFmUsername,
    'listenBrainzUsername': listenBrainzUsername,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    navigationStyle: NavigationStyle.fromName(
      json['navigationStyle'] as String?,
    ),
    accentColorValue:
        json['accentColorValue'] as int? ?? AccentPalette.defaultColorValue,
    interfaceMaterial: InterfaceMaterial.fromName(
      json['interfaceMaterial'] as String?,
    ),
    defaultExportFormat: ExportFormat.fromName(
      json['defaultExportFormat'] as String?,
    ),
    hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
    lastFmUsername: (json['lastFmUsername'] as String? ?? '')
        .trim()
        .replaceFirst(RegExp(r'^@+'), ''),
    listenBrainzUsername: (json['listenBrainzUsername'] as String? ?? '')
        .trim()
        .replaceFirst(RegExp(r'^@+'), ''),
  );

  static AppSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return defaults;
    try {
      return AppSettings.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return defaults;
    }
  }

  String encode() => jsonEncode(toJson());
}

class ExperimentalSettings {
  const ExperimentalSettings({
    this.blur = 18,
    this.backgroundOpacity = 0.65,
    this.borderOpacity = 0.25,
    this.cornerRadius = 24,
    this.shadowStrength = 0.45,
    this.glowStrength = 0.0,
    this.animationSpeed = 1.0,
    this.material = InterfaceMaterial.glass,
    this.navigationElevation = 10,
  });

  static const defaults = ExperimentalSettings();

  final double blur;
  final double backgroundOpacity;
  final double borderOpacity;
  final double cornerRadius;
  final double shadowStrength;
  final double glowStrength;
  final double animationSpeed;
  final InterfaceMaterial material;
  final double navigationElevation;

  ExperimentalSettings copyWith({
    double? blur,
    double? backgroundOpacity,
    double? borderOpacity,
    double? cornerRadius,
    double? shadowStrength,
    double? glowStrength,
    double? animationSpeed,
    InterfaceMaterial? material,
    double? navigationElevation,
  }) => ExperimentalSettings(
    blur: blur ?? this.blur,
    backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
    borderOpacity: borderOpacity ?? this.borderOpacity,
    cornerRadius: cornerRadius ?? this.cornerRadius,
    shadowStrength: shadowStrength ?? this.shadowStrength,
    glowStrength: glowStrength ?? this.glowStrength,
    animationSpeed: animationSpeed ?? this.animationSpeed,
    material: material ?? this.material,
    navigationElevation: navigationElevation ?? this.navigationElevation,
  );

  Map<String, dynamic> toJson() => {
    'blur': blur,
    'backgroundOpacity': backgroundOpacity,
    'borderOpacity': borderOpacity,
    'cornerRadius': cornerRadius,
    'shadowStrength': shadowStrength,
    'glowStrength': glowStrength,
    'animationSpeed': animationSpeed,
    'material': material.name,
    'navigationElevation': navigationElevation,
  };

  factory ExperimentalSettings.fromJson(
    Map<String, dynamic> json,
  ) => ExperimentalSettings(
    blur: (json['blur'] as num?)?.toDouble() ?? defaults.blur,
    backgroundOpacity:
        (json['backgroundOpacity'] as num?)?.toDouble() ??
        defaults.backgroundOpacity,
    borderOpacity:
        (json['borderOpacity'] as num?)?.toDouble() ?? defaults.borderOpacity,
    cornerRadius:
        (json['cornerRadius'] as num?)?.toDouble() ?? defaults.cornerRadius,
    shadowStrength:
        (json['shadowStrength'] as num?)?.toDouble() ?? defaults.shadowStrength,
    glowStrength:
        (json['glowStrength'] as num?)?.toDouble() ?? defaults.glowStrength,
    animationSpeed:
        (json['animationSpeed'] as num?)?.toDouble() ?? defaults.animationSpeed,
    material: InterfaceMaterial.fromName(json['material'] as String?),
    navigationElevation:
        (json['navigationElevation'] as num?)?.toDouble() ??
        defaults.navigationElevation,
  );

  static ExperimentalSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return defaults;
    try {
      return ExperimentalSettings.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return defaults;
    }
  }

  String encode() => jsonEncode(toJson());
}
