import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/theme/showcard_tokens.dart';

const cardColorPresets = <int>[
  0xFFFFFFFF,
  0xFFFF7D6E,
  0xFF7C97FF,
  0xFFB48CFF,
  0xFFFF7FB8,
  0xFF8FD9FF,
  0xFFFFD479,
  0xFF52E5C4,
  0xFFE11D48,
  0xFF0EA5E9,
  0xFFF5B54B,
  0xFFE05A2B,
  0xFF1F8FFF,
  0xFF111114,
  0xFFF3ECDD,
  0xFF000000,
];

String hexForColor(int value) =>
    '#${(value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

int? parseHexColor(String raw) {
  final clean = raw.trim().replaceAll('#', '');
  if (clean.length == 3 && RegExp(r'^[0-9a-fA-F]{3}$').hasMatch(clean)) {
    final expanded = clean.split('').map((c) => '$c$c').join();
    return 0xFF000000 | int.parse(expanded, radix: 16);
  }
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(clean)) return null;
  return 0xFF000000 | int.parse(clean, radix: 16);
}

Future<int?> showCardColorPicker(
  BuildContext context, {
  required String title,
  required int initialValue,
  bool allowAlpha = false,
}) {
  return showDialog<int>(
    context: context,
    builder: (context) => _ColorPickerDialog(
      title: title,
      initialValue: initialValue,
      allowAlpha: allowAlpha,
    ),
  );
}

class _ColorPickerDialog extends StatefulWidget {
  const _ColorPickerDialog({
    required this.title,
    required this.initialValue,
    this.allowAlpha = false,
  });
  final String title;
  final int initialValue;
  final bool allowAlpha;

  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  late int _selected = widget.initialValue;
  late double _alpha = ((widget.initialValue >> 24) & 0xFF) / 255;
  late final TextEditingController _hex = TextEditingController(
    text: hexForColor(widget.initialValue),
  );
  String? _error;

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  int get _value =>
      (_alpha * 255).round().clamp(0, 255) << 24 | (_selected & 0xFFFFFF);

  void _pick(int rgb) {
    setState(() {
      _selected = 0xFF000000 | (rgb & 0xFFFFFF);
      _hex.text = hexForColor(_selected);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text(widget.title)),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Color(_value),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 64,
                decoration: BoxDecoration(
                  color: Color(_value),
                  borderRadius: BorderRadius.circular(
                    ShowcardTokens.radiusSmall,
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('PRESETS', style: ShowcardType.eyebrow),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final preset in cardColorPresets)
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _pick(preset),
                      child: AnimatedContainer(
                        duration: ShowcardTokens.durFast,
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Color(preset),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: (_selected & 0xFFFFFF) == (preset & 0xFFFFFF)
                                ? accent
                                : Colors.white.withValues(alpha: 0.16),
                            width: (_selected & 0xFFFFFF) == (preset & 0xFFFFFF)
                                ? 2.5
                                : 1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (widget.allowAlpha) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text('Opacity', style: ShowcardType.label),
                    ),
                    Text(
                      '${(_alpha * 100).round()}%',
                      style: const TextStyle(
                        color: ShowcardTokens.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _alpha,
                  onChanged: (v) => setState(() => _alpha = v),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _hex,
                maxLength: 7,
                style: ShowcardType.mono,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
                ],
                decoration: InputDecoration(
                  labelText: 'Hex color',
                  errorText: _error,
                  counterText: '',
                  isDense: true,
                ),
                onChanged: (value) {
                  final parsed = parseHexColor(value);
                  setState(() {
                    _error = parsed == null
                        ? 'Use a 6-digit hex color, for example #B8F36B.'
                        : null;
                    if (parsed != null) _selected = parsed;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _error != null
              ? null
              : () => Navigator.of(context).pop(_value),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
