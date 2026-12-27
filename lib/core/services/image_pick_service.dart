import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import 'image_ref_store_stub.dart'
    if (dart.library.io) 'image_ref_store_io.dart';

Future<String?> pickImageReference() async {
  try {
    final bool mobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (mobile) {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
      );
      if (file == null) return null;
      final bytes = await file.readAsBytes();
      final ext = _extensionOf(file.name);
      return await storePickedImage(bytes, extension: ext);
    }

    final XFile? file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Images',
          extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'],
        ),
      ],
    );
    if (file == null) return null;
    final original = await file.readAsBytes();
    final prepared = await compute(_prepareImageBytes, original);
    if (prepared != null) {
      return await storePickedImage(prepared, extension: 'jpg');
    }
    return await storePickedImage(original, extension: _extensionOf(file.name));
  } catch (error) {
    debugPrint('Image pick failed: $error');
    return null;
  }
}

String _extensionOf(String name) {
  final ext = p.extension(name).replaceFirst('.', '').toLowerCase();
  if (ext.isEmpty) return 'jpg';
  return switch (ext) {
    'jpeg' || 'jpg' => 'jpg',
    'png' || 'webp' || 'gif' || 'bmp' => ext,
    _ => 'jpg',
  };
}

Uint8List? _prepareImageBytes(Uint8List bytes) {
  try {
    var image = img.decodeImage(bytes);
    if (image == null) return null;
    const maxSide = 1600;
    final longest = math.max(image.width, image.height);
    if (longest > maxSide) {
      final scale = maxSide / longest;
      image = img.copyResize(
        image,
        width: math.max(1, (image.width * scale).round()),
        height: math.max(1, (image.height * scale).round()),
        interpolation: img.Interpolation.average,
      );
    }
    if (image.numChannels == 4 || image.hasAlpha) {
      final flattened = img.Image(
        width: image.width,
        height: image.height,
        numChannels: 3,
      );
      img.fill(flattened, color: img.ColorRgb8(13, 13, 15));
      img.compositeImage(flattened, image);
      return img.encodeJpg(flattened, quality: 88);
    }
    return img.encodeJpg(image, quality: 88);
  } catch (_) {
    return null;
  }
}
