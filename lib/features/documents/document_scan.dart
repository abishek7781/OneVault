import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../services/crypto_service.dart';

/// A document photo captured with the camera and already encrypted into
/// the app's attachments directory, ready to be attached to a [Document].
class CapturedAttachment {
  const CapturedAttachment({required this.filePath, required this.fileName});

  final String filePath;
  final String fileName;
}

/// Opens the camera so the user can photograph a physical document, then
/// encrypts the photo into the attachments directory. Returns null if the
/// user cancels instead of taking a photo.
Future<CapturedAttachment?> captureDocumentScan() async {
  final photo = await ImagePicker().pickImage(
    source: ImageSource.camera,
    maxWidth: 2400,
    imageQuality: 90,
  );
  if (photo == null) return null;

  final docsDir = await getApplicationDocumentsDirectory();
  final attachmentsDir = Directory(p.join(docsDir.path, 'attachments'));
  await attachmentsDir.create(recursive: true);

  final ext = p.extension(photo.path).isEmpty
      ? '.jpg'
      : p.extension(photo.path);
  final storedPath = p.join(attachmentsDir.path, '${const Uuid().v4()}$ext');
  await CryptoService.instance.encryptFile(File(photo.path), File(storedPath));

  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  final fileName =
      'Scan ${now.year}-${two(now.month)}-${two(now.day)} '
      '${two(now.hour)}${two(now.minute)}$ext';

  return CapturedAttachment(filePath: storedPath, fileName: fileName);
}
