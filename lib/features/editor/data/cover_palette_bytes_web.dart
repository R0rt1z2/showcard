import 'dart:typed_data';

Future<Uint8List> readLocalCoverBytesPlatform(String path) {
  throw UnsupportedError('Local image files are not readable in the browser.');
}
