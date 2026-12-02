import 'dart:io';

import 'package:share_plus/share_plus.dart';

import 'package:expense_manager/core/services/export_file_writer.dart';
import 'package:expense_manager/data/models/export_result.dart';

/// Stores exports as complete files, then shares them only on request.
///
/// Android exports are saved to the public Downloads folder in an app-named
/// subfolder. Other platforms use their Documents directory. Writing a file
/// instead of a very large text body prevents share targets from truncating
/// long CSV/JSON exports, and showing the result before sharing tells the user
/// exactly what was created and where it lives.
class ExportShareService {
  ExportShareService({
    ExportFileWriter? writer,
    Future<void> Function(ShareParams params)? sender,
  }) : _writer = writer ?? _defaultWriter,
       _sender = sender ?? _defaultSender;

  final ExportFileWriter _writer;
  final Future<void> Function(ShareParams params) _sender;

  static ExportFileWriter get _defaultWriter => Platform.isAndroid
      ? AndroidDownloadsExportFileWriter()
      : DocumentsExportFileWriter();

  static Future<void> _defaultSender(ShareParams params) =>
      SharePlus.instance.share(params);

  /// Writes the export and returns metadata for an "Export Ready" confirmation.
  /// No share sheet is opened here.
  Future<ExportResult> prepareExport(
    String content, {
    required String name,
    required String extension,
    required String contentsLabel,
    String? subject,
  }) async {
    final safeName = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final safeExtension = extension.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .replaceAll('.', '-');
    final fileName =
        '${safeName}_$stamp.${safeExtension.isEmpty ? 'txt' : safeExtension}';

    final file = await _writer.write(fileName, content);
    return ExportResult(
      file: file,
      fileName: fileName,
      locationLabel: _writer.locationLabel,
      contentsLabel: contentsLabel,
      byteCount: await file.length(),
      subject: subject,
    );
  }

  /// Opens the system share sheet for an already-saved export.
  Future<void> shareExport(ExportResult result) => _sender(
    ShareParams(files: [XFile(result.file.path)], subject: result.subject),
  );
}
