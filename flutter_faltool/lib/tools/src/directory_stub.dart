/// Web has no directories; saving to a path is not supported there.
Future<void> ensureDirectoryExists(String directoryPath) async {}

/// Web has no files; every path is name-only.
bool fileExists(String path) => false;
