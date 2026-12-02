import 'dart:io';

import 'package:file_picker/file_picker.dart';

/// Picks and reads a JSON backup. Kept behind an interface so the import
/// vertical slice can be tested without a real system file picker.
abstract class BackupFilePicker {
  Future<String?> pickJsonPath();
  Future<String> read(String path);
}

class FilePickerBackupFilePicker implements BackupFilePicker {
  @override
  Future<String?> pickJsonPath() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    return file?.path;
  }

  @override
  Future<String> read(String path) => File(path).readAsString();
}
