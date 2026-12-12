part of '../json_to_arb.dart';

Map<String, dynamic> readAllJsonFilesForLanguage(LangaugeModel language, JsonToArbModel model) {
  final Map<String, dynamic> combinedContent = {};
  final sources = {};
  for (var jsonFile in language.jsonFiles) {
    try {
      final fileContent = readAndProcessJsonFile(jsonFile, model);
      for (var entry in fileContent.entries) {
        combinedContent.putUnique(entry.key, entry.value, 'in ${jsonFile.path}, already from ${sources[entry.key]}');

        sources[entry.key] = jsonFile.path;
      }
    } on SkipFileException {
      continue;
    }
  }

  return combinedContent;
}

Map<String, dynamic> readAndProcessJsonFile(File jsonFile, JsonToArbModel model) {
  try {
    final fileContent = jsonFile.readAsStringSync();

    handleJsonFileErrors(fileContent, jsonFile.path);

    final normalizedSource = model.source.replaceAll('\\', '/');
    final normalizedPath = jsonFile.path.replaceAll('\\', '/');

    String relativePath = normalizedPath;
    if (relativePath.startsWith(normalizedSource)) {
      relativePath = relativePath.substring(normalizedSource.length);
    }
    if (relativePath.startsWith('/')) {
      relativePath = relativePath.substring(1);
    }

    final parts = relativePath.split('/').where((part) => part.isNotEmpty).toList();
    if (parts.isNotEmpty && model.locales.contains(parts.first)) {
      parts.removeAt(0);
    }

    if (parts.isEmpty) {
      throw JsonToArbException('Could not derive key prefix from path: ${jsonFile.path}');
    }

    String fileName = parts.first.replaceAll('.json', '').replaceAll('.', '');
    for (int i = 1; i < parts.length; i++) {
      String word = parts[i].replaceAll('.json', '').replaceAll('.', '');
      String capitalized = word[0].toUpperCase() + word.substring(1);

      fileName += capitalized;
    }

    final Map<String, dynamic> jsonMap = jsonDecode(fileContent);

    final flattenedJson = flattenJson(jsonMap, parentKey: fileName);
    checkOrphanMetadata(flattenedJson, jsonFile.path);

    return flattenedJson;
  } on SkipFileException {
    Logger.warning('Skipping file due to previous error: ${jsonFile.path}');
    rethrow;
  } catch (e) {
    throw JsonToArbException('Failed to read and process file ${jsonFile.path}: $e');
  }
}

String joinKey(String parent, String key) => parent.isEmpty ? key : '$parent${key[0].toUpperCase()}${key.substring(1)}';

Map<String, dynamic> flattenJson(Map<String, dynamic> json, {String parentKey = ''}) {
  final Map<String, dynamic> result = {};

  json.forEach((key, value) {
    if (key.startsWith('@@')) return;
    if (key.startsWith('@')) {
      result['@${joinKey(parentKey, key.substring(1))}'] = value;
      return;
    }

    final newKey = joinKey(parentKey, key);
    if (value is Map<String, dynamic>) {
      flattenJson(value, parentKey: newKey).forEach((k, v) => result.putUnique(k, v, 'nested under "$key"'));
    } else {
      result.putUnique(newKey, value, 'key "$key"');
    }
  });

  return result;
}

void checkOrphanMetadata(Map<String, dynamic> flat, String filePath) {
  for (final key in flat.keys.where((k) => k.startsWith('@'))) {
    if (!flat.containsKey(key.substring(1))) {
      throw JsonToArbException('Metadata "$key" has no matching key in $filePath');
    }
  }
}
