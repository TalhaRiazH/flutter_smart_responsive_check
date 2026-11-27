import 'dart:io';

/// Lists `*.dart` files under [path] recursively.
List<String> listDartFiles(String path) {
  final directory = Directory(path);
  if (!directory.existsSync()) return const [];

  final files = <String>[];
  for (final entity in directory.listSync(recursive: true)) {
    if (entity is! File) continue;
    if (!entity.path.endsWith('.dart')) continue;
    if (entity.path.contains('.dart_tool/') ||
        entity.path.endsWith('.g.dart') ||
        entity.path.endsWith('.freezed.dart')) {
      continue;
    }
    files.add(entity.path);
  }
  return files;
}

/// Reads a UTF-8 text file.
String readFileAsString(String path) => File(path).readAsStringSync();

/// Whether filesystem helpers are available.
bool get supportsFileScan => true;
