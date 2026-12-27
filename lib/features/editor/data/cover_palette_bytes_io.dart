import 'dart:io';
import 'dart:typed_data';

Future<Uint8List> readLocalCoverBytesPlatform(String path) =>
    File(path.replaceFirst('file://', '')).readAsBytes();
