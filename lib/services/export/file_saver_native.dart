import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

Future<String?> saveBinaryFileImpl({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
  required String extension,
}) async {
  if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
    final chosenPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Export NeuroGuard Report',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: <String>[extension],
    );
    if (chosenPath == null || chosenPath.isEmpty) return null;

    final normalizedPath = chosenPath.toLowerCase().endsWith('.$extension')
        ? chosenPath
        : '$chosenPath.$extension';
    final file = File(normalizedPath);
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  // Android / iOS: prefer system save picker when bytes parameter is handled,
  // otherwise save inside the application documents directory.
  try {
    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save NeuroGuard Report',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: <String>[extension],
      bytes: bytes,
    );
    if (savedPath != null && savedPath.isNotEmpty) {
      return savedPath;
    }
  } catch (_) {
    // Fall back to app documents storage below.
  }

  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
