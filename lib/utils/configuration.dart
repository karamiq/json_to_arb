part of '../json_to_arb.dart';

// load the configuration from pubspec.yaml
JsonToArbModel config() {
  // YamlMap representation of pubspec.yaml
  final pubspecYaml = getYamlFileFromPubspec();

  // check if the required section exists
  final section = pubspecYaml[Keys.jsonToArb];
  if (section == null) {
    throw JsonToArbException(
      'Missing "${Keys.jsonToArb}" section in pubspec.yaml',
    );
  }
  if (section is! YamlMap) {
    throw JsonToArbException(
      '"${Keys.jsonToArb}" in pubspec.yaml must contain the options '
      '"${Keys.source}", "${Keys.output}" and "${Keys.locales}"',
    );
  }
  for (final key in [Keys.source, Keys.output, Keys.locales]) {
    if (section[key] == null) {
      throw JsonToArbException(
        'Missing "$key" key in "${Keys.jsonToArb}" section of pubspec.yaml',
      );
    }
  }
  return JsonToArbModel.fromYaml(section);
}
