import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'package:expense_manager/core/constants/app.dart';

/// Saves a finished export and returns a local file that can be shared.
abstract class ExportFileWriter {
  Future<File> write(String fileName, String content);

  /// User-visible folder where the durable export is saved.
  String get locationLabel;
}

/// Durable fallback for platforms without a public Downloads API.
///
/// On desktop and iOS the app's Documents directory is the user-visible place
/// for generated documents. Exports still live in an app-named folder.
class DocumentsExportFileWriter implements ExportFileWriter {
  DocumentsExportFileWriter({Future<Directory> Function()? baseDirectory})
    : _baseDirectory = baseDirectory ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _baseDirectory;

  @override
  String get locationLabel => 'Documents/$exportFolderName';

  @override
  Future<File> write(String fileName, String content) async {
    final base = await _baseDirectory();
    final directory = Directory(
      '${base.path}${Platform.pathSeparator}$exportFolderName',
    );
    await directory.create(recursive: true);
    return _writeAtomically(directory, fileName, content);
  }
}

/// Saves into the public Android Downloads folder via MediaStore.
///
/// MediaStore is required on Android 10+ for a file that is visible outside the
/// app's sandbox. A same-named copy is kept in temporary app storage because
/// share_plus shares local file paths rather than MediaStore content URIs.
class AndroidDownloadsExportFileWriter implements ExportFileWriter {
  static const _channel = MethodChannel(
    'com.expensemanager.expense_manager/export',
  );

  AndroidDownloadsExportFileWriter({
    Future<String> Function(String fileName, String content, String folderName)?
    downloadSaver,
    Future<Directory> Function()? shareDirectory,
  }) : _downloadSaver = downloadSaver ?? _saveToDownloads,
       _shareDirectory = shareDirectory ?? getTemporaryDirectory;

  final Future<String> Function(
    String fileName,
    String content,
    String folderName,
  )
  _downloadSaver;
  final Future<Directory> Function() _shareDirectory;

  @override
  String get locationLabel => 'Download/$exportFolderName';

  static Future<String> _saveToDownloads(
    String fileName,
    String content,
    String folderName,
  ) async {
    final uri = await _channel.invokeMethod<String>('writeDownload', {
      'fileName': fileName,
      'content': content,
      'folderName': folderName,
    });
    if (uri == null || uri.isEmpty) {
      throw FileSystemException('Android export save returned no URI');
    }
    return uri;
  }

  @override
  Future<File> write(String fileName, String content) async {
    await _downloadSaver(fileName, content, exportFolderName);

    final temp = await _shareDirectory();
    final shareDirectory = Directory(
      '${temp.path}${Platform.pathSeparator}export_share',
    );
    await shareDirectory.create(recursive: true);
    return _writeAtomically(shareDirectory, fileName, content);
  }
}

Future<File> _writeAtomically(
  Directory directory,
  String fileName,
  String content,
) async {
  final file = File('${directory.path}${Platform.pathSeparator}$fileName');
  final partial = File('${file.path}.part');
  try {
    await partial.writeAsString(content, flush: true);
    if (await file.exists()) await file.delete();
    await partial.rename(file.path);
  } catch (_) {
    if (await partial.exists()) await partial.delete();
    rethrow;
  }
  return file;
}
