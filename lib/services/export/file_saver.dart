import 'dart:typed_data';

import 'file_saver_stub.dart'
    if (dart.library.io) 'file_saver_native.dart'
    if (dart.library.js_interop) 'file_saver_web.dart' as impl;

/// Saves raw binary bytes to disk (Desktop/Mobile) or downloads them in browser (Web).
/// Returns a human-readable confirmation path/label, or `null` if cancelled by the user.
Future<String?> saveBinaryFile({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
  required String extension,
}) {
  return impl.saveBinaryFileImpl(
    bytes: bytes,
    fileName: fileName,
    mimeType: mimeType,
    extension: extension,
  );
}
