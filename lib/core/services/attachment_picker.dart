import 'package:file_picker/file_picker.dart';

/// Picks an attachment path without putting platform I/O in the form widget.
abstract class AttachmentPicker {
  Future<String?> pickAttachmentPath();
}

class FilePickerAttachmentPicker implements AttachmentPicker {
  @override
  Future<String?> pickAttachmentPath() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
    );
    return file?.path;
  }
}
