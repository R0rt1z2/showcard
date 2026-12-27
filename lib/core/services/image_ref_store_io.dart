import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String> storePickedImage(Uint8List bytes, {String? extension}) async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory(p.join(docs.path, 'showcard_images'));
  await dir.create(recursive: true);
  final ext = (extension ?? 'jpg').toLowerCase();
  final stamp = DateTime.now().microsecondsSinceEpoch;
  final file = File(p.join(dir.path, 'img_${stamp}_${bytes.length}.$ext'));
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
