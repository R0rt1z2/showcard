import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

class Directory {
  Directory(this.path);

  final String path;

  Future<Directory> create({bool recursive = false}) async => this;
}

class File {
  File(this.path);

  final String path;

  Directory get parent => Directory(path);

  Future<File> writeAsBytes(List<int> bytes, {bool flush = false}) async =>
      this;
}

class Platform {
  static bool get isAndroid => false;
  static bool get isWindows => false;
  static bool get isLinux => false;
  static bool get isMacOS => false;
}

void downloadBytes({
  required Uint8List bytes,
  required String name,
  required String mimeType,
}) {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType));
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = name
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
}
