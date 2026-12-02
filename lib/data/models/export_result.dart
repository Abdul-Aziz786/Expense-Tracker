import 'dart:io';

/// Identifies an export command without exposing file names, labels or counts
/// to widgets. The provider maps each kind to its repository-backed command.
enum ExportKind { jsonBackup, allTransactionsCsv, filteredTransactionsCsv }

/// A completed, durable export that can be inspected before it is shared.
class ExportResult {
  const ExportResult({
    required this.file,
    required this.fileName,
    required this.locationLabel,
    required this.contentsLabel,
    required this.byteCount,
    this.subject,
  });

  /// Local copy used by share targets. The durable copy is described by
  /// [locationLabel] (Android keeps both under different storage roots).
  final File file;
  final String fileName;
  final String locationLabel;
  final String contentsLabel;
  final int byteCount;
  final String? subject;

  String get sizeLabel {
    if (byteCount >= 1024 * 1024) {
      return '${(byteCount / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (byteCount >= 1024) return '${(byteCount / 1024).round()} KB';
    return '$byteCount B';
  }
}

/// Formats a record count for the export summary, e.g. "1 Transaction" or
/// "220 Transactions".
String exportCountLabel(int count, String singular) =>
    '$count $singular${count == 1 ? '' : 's'}';

/// Generated JSON backup with its record counts.
class JsonExport {
  const JsonExport({
    required this.content,
    required this.transactionCount,
    required this.supportingCount,
  });

  final String content;
  final int transactionCount;
  final int supportingCount;
}

/// Generated CSV export with its row count.
class CsvExport {
  const CsvExport({required this.content, required this.rowCount});

  final String content;
  final int rowCount;
}
