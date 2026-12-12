part of '../json_to_arb.dart';

// Get all JSON files for a specific locale
List<File> getJsonFiles(String source, String locale) {
  final directory = Directory('$source/$locale');
  if (!directory.existsSync()) {
    throw JsonToArbException('Directory not found: $source/$locale');
  }
  try {
    // Recursively list all .json files in the directory and subdirectories
    final files = directory
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.json'))
        .toList();
    return files;
  } on FileSystemException catch (e) {
    throw JsonToArbException(
      'Failed to list JSON files in $source/$locale: ${e.message}',
    );
  }
}
