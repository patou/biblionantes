import 'dart:convert';
import 'dart:io';

void main() {
  final covers = <String, String>{};
  for (final file in Directory(
    'test/support/covers',
  ).listSync().whereType<File>()) {
    final name = file.uri.pathSegments.last;
    if (name.endsWith('.png')) {
      covers[name.substring(0, name.length - 4)] = base64Encode(
        file.readAsBytesSync(),
      );
    }
  }
  if (covers.isEmpty) throw StateError('No local cover fixtures found');
  File(
    '.dart_tool/android-cover-fixtures.json',
  ).writeAsStringSync(jsonEncode({'ANDROID_TEST_COVERS': jsonEncode(covers)}));
}
