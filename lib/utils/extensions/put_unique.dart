part of '../../json_to_arb.dart';

/// It does two important tasks:
///
/// Stores [key] → [value], throwing [JsonToArbException] if [key] already exists.
/// [where] builds the error context lazily, only when a duplicate is found.
extension PutUnique on Map<String, dynamic> {
  void putUnique(String key, dynamic value, String where) {
    if (containsKey(key)) {
      throw JsonToArbException('Duplicate key "$key" ($where)');
    }
    this[key] = value;
  }
}
