part of '../json_to_arb.dart';

// read and parse the pubspec.yaml file
YamlMap getYamlFileFromPubspec() {
  // check if the detecated json_to_arb.yaml file exists
  final jsonToArbYaml = File('json_to_arb.yaml');
  final file = jsonToArbYaml.existsSync()
      ? jsonToArbYaml
      : File('pubspec.yaml');
  if (!file.existsSync()) {
    throw JsonToArbException('pubspec.yaml not found');
  }

  final Object? doc;
  try {
    doc = loadYaml(file.readAsStringSync());
  } on YamlException catch (e) {
    throw JsonToArbException('Invalid YAML in ${file.path}: ${e.message}');
  }
  if (doc is! YamlMap) {
    throw JsonToArbException('${file.path} is empty or not a YAML map');
  }
  return doc;
}
