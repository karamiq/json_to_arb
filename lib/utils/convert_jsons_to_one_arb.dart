part of '../json_to_arb.dart';

/// Converts a list of language JSON files to a single ARB format.
/// Handles empty and malformed JSON files gracefully.

void convertJsonsToOneArb(List<LangaugeModel> languages) {
  try {
    for (var language in languages) {
      // Use the new file reader function to get all content for this language
      final arbContent = readAllJsonFilesForLanguage(language, _jsonToArbModel);

      // Write the ARB file
      final arbFileName = '${_jsonToArbModel.output}/app_${language.code}.arb';
      final arbFile = File(arbFileName);
      final encoder = JsonEncoder.withIndent('  ');
      arbFile.writeAsStringSync(encoder.convert(arbContent));
      Logger.success('Generated ARB file: $arbFileName');
    }
    Logger.success('All ARB files generated successfully.');
  } on JsonToArbException {
    rethrow; // already a complete message
  } catch (e) {
    throw JsonToArbException('Failed to convert JSON to ARB: $e');
  }
}

/// Handles JSON file content errors: empty, malformed, or wrong root type.
/// The messages don't name the file: the caller adds the path.
void handleJsonFileErrors(String fileContent, String filePath) {
  if (fileContent.trim().isEmpty) {
    throw SkipFileException('JSON file is empty, skipping: $filePath');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(fileContent);
  } on FormatException catch (e) {
    final at = e.offset == null ? '' : ' (at character ${e.offset! + 1})';
    throw FormatException('Invalid JSON: ${e.message}$at');
  }
  if (decoded is! Map<String, dynamic>) {
    throw FormatException(
      'The JSON root must be an object, got ${decoded.runtimeType}',
    );
  }
}
