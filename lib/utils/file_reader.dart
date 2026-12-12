part of '../json_to_arb.dart';

Map<String, dynamic> readAllJsonFilesForLanguage(
  LangaugeModel language,
  JsonToArbModel model,
) {
  Directory(model.output).createSync(recursive: true);
  final Map<String, dynamic> combinedContent = {};
  final sources = {};
  for (var jsonFile in language.jsonFiles) {
    try {
      final fileContent = readAndProcessJsonFile(jsonFile, model);
      for (var entry in fileContent.entries) {
        combinedContent.putUnique(
          entry.key,
          entry.value,
          'in ${jsonFile.path}, already from ${sources[entry.key]}',
        );

        sources[entry.key] = jsonFile.path;
      }
    } on SkipFileException {
      continue;
    }
  }

  return combinedContent;
}

Map<String, dynamic> readAndProcessJsonFile(
  File jsonFile,
  JsonToArbModel model,
) {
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

    final parts = relativePath
        .split('/')
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isNotEmpty && model.locales.contains(parts.first)) {
      parts.removeAt(0);
    }

    if (parts.isEmpty) {
      throw JsonToArbException(
        'Could not derive key prefix from path: ${jsonFile.path}',
      );
    }

    // Only the file's own trailing .json is an extension; keep the rest.
    final last = parts.removeLast();
    parts.add(
      last.endsWith('.json') ? last.substring(0, last.length - 5) : last,
    );
    final segments = parts.map(toCamel).toList();
    final fileName = segments.contains('') ? '' : segments.reduce(joinKey);
    if (!RegExp(r'^[a-z][a-zA-Z0-9]*$').hasMatch(fileName)) {
      throw JsonToArbException(
        'Cannot build a valid key prefix (got "$fileName"). File and folder '
        'names must start with a letter and contain only letters, digits, '
        '"_", "-", "." or spaces.',
      );
    }

    final Map<String, dynamic> jsonMap = jsonDecode(fileContent);

    final flattenedJson = flattenJson(jsonMap, parentKey: fileName);
    checkOrphanMetadata(flattenedJson);

    return flattenedJson;
  } on SkipFileException {
    Logger.warning('Skipping file due to previous error: ${jsonFile.path}');
    rethrow;
  } on JsonToArbException catch (e) {
    // Inner errors don't name the file; add the path here, once.
    throw JsonToArbException('${jsonFile.path}: ${e.message}');
  } on FormatException catch (e) {
    throw JsonToArbException('${jsonFile.path}: ${e.message}');
  } on FileSystemException catch (e) {
    final reason = e.osError == null ? '' : ' (${e.osError!.message})';
    throw JsonToArbException('${jsonFile.path}: ${e.message}$reason');
  } catch (e) {
    throw JsonToArbException('${jsonFile.path}: $e');
  }
}

String joinKey(String parent, String key) =>
    parent.isEmpty ? key : '$parent${key[0].toUpperCase()}${key.substring(1)}';

Map<String, dynamic> flattenJson(
  Map<String, dynamic> json, {
  String parentKey = '',
}) {
  final Map<String, dynamic> result = {};

  json.forEach((key, value) {
    if (key.startsWith('@@')) return;
    if (key.startsWith('@')) {
      result['@${joinKey(parentKey, key.substring(1))}'] = value;
      return;
    }

    final newKey = joinKey(parentKey, key);
    if (value is Map<String, dynamic>) {
      flattenJson(
        value,
        parentKey: newKey,
      ).forEach((k, v) => result.putUnique(k, v, 'nested under "$key"'));
    } else {
      if (value is! String) {
        throw JsonToArbException(
          'Value of "$newKey" must be a string, got ${value.runtimeType}: '
          '$value',
        );
      }
      result.putUnique(newKey, value, 'key "$key"');
    }
  });

  return result;
}

void checkOrphanMetadata(Map<String, dynamic> flat) {
  for (final key in flat.keys.where((k) => k.startsWith('@'))) {
    if (!flat.containsKey(key.substring(1))) {
      throw JsonToArbException('Metadata "$key" has no matching key');
    }
  }
}

// home_screen → homeScreen, user-profile → userProfile, home.page → homePage,
// HomeScreen → homeScreen, HOME_SCREEN → homeScreen. Returns '' if s has no
// words.
String toCamel(String s) {
  final words = s
      .split(RegExp(r'[_\-.\s]+'))
      .where((w) => w.isNotEmpty)
      .map((w) => w == w.toUpperCase() ? w.toLowerCase() : w)
      .toList();
  if (words.isEmpty) return '';
  final first = words.first[0].toLowerCase() + words.first.substring(1);
  return first +
      words.skip(1).map((w) => w[0].toUpperCase() + w.substring(1)).join();
}
