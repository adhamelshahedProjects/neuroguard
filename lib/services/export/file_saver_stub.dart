import 'dart:typed_data';

Future<String?> saveBinaryFileImpl({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
  required String extension,
}) async {
  throw UnsupportedError('File export is not supported on this platform.');
}
