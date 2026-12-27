bool isRemoteImageUrl(String? ref) {
  final value = ref?.trim() ?? '';
  return value.startsWith('http://') || value.startsWith('https://');
}

bool isDataImageRef(String? ref) =>
    (ref?.trim() ?? '').startsWith('data:image/');

bool isLocalFileRef(String? ref) {
  final value = ref?.trim() ?? '';
  if (value.isEmpty || isRemoteImageUrl(value) || isDataImageRef(value)) {
    return false;
  }
  return true;
}

bool isPickedImageRef(String? ref) =>
    isDataImageRef(ref) || isLocalFileRef(ref);

String localPathFromRef(String ref) {
  final value = ref.trim();
  if (value.startsWith('file://')) {
    return Uri.tryParse(value)?.toFilePath() ??
        value.replaceFirst('file://', '');
  }
  return value;
}
