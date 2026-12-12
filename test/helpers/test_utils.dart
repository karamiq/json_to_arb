import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Runs [body] and returns everything it printed, one entry per print call.
List<String> capturePrints(void Function() body) {
  final lines = <String>[];
  runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => lines.add(line),
    ),
  );
  return lines;
}

/// Creates a fresh temporary directory that is deleted after the test.
Directory createTempDir(void Function(void Function()) addTearDown) {
  final dir = Directory.systemTemp.createTempSync('json_to_arb_test_');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  return dir;
}

/// Writes [content] to [root]/[relativePath], creating parent folders.
/// Maps and lists are JSON-encoded, strings are written as-is.
File writeFile(Directory root, String relativePath, Object content) {
  final file = File('${root.path}/$relativePath');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content is String ? content : jsonEncode(content));
  return file;
}

/// Copies the contents of [source] into [destination], recursively.
void copyDirectory(Directory source, Directory destination) {
  destination.createSync(recursive: true);
  for (final entity in source.listSync(recursive: true)) {
    final relative = entity.path.substring(source.path.length + 1);
    if (entity is Directory) {
      Directory('${destination.path}/$relative').createSync(recursive: true);
    } else if (entity is File) {
      final target = File('${destination.path}/$relative');
      target.parent.createSync(recursive: true);
      entity.copySync(target.path);
    }
  }
}

/// Removes ANSI color codes so assertions can match plain text.
String stripAnsi(String text) => text.replaceAll(RegExp(r'\x1B\[[0-9;]*m'), '');
