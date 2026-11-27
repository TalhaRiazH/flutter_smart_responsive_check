/// Web / WASM stub — filesystem scanning is unavailable.
List<String> listDartFiles(String path) {
  throw UnsupportedError(
    'scanDirectoryPath requires dart:io (VM / mobile / desktop). '
    'Use scanSource on web/WASM, or run bin/responsive_check.dart.',
  );
}

/// Web / WASM stub.
String readFileAsString(String path) {
  throw UnsupportedError(
    'Reading files requires dart:io. Use scanSource on web/WASM.',
  );
}

/// Whether filesystem helpers are available.
bool get supportsFileScan => false;
