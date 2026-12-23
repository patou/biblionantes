import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'screens.dart';

List<int> Function(Uri) androidCoverFixtures({
  String encoded = const String.fromEnvironment('ANDROID_TEST_COVERS'),
}) {
  if (encoded.isEmpty) {
    throw StateError('The Android test must bundle its local cover fixtures');
  }
  final decoded = jsonDecode(encoded) as Map<String, dynamic>;
  final fixtures = decoded.map(
    (id, bytes) => MapEntry(id, base64Decode(bytes as String)),
  );
  if (fixtures.isEmpty) throw StateError('No local cover fixtures found');
  return (url) {
    final bytes = fixtures[fixtureCoverId(url)];
    if (url.path != '/in/rest/Thumb/image' || bytes == null || bytes.isEmpty) {
      throw StateError('Missing local cover fixture');
    }
    return bytes;
  };
}

// A debug-only client is safe here only if it really served an image before
// the test starts the app, which would otherwise construct catalogue URLs.
Future<void> runAfterOfflineCoverProbe({
  required Future<void> Function(Uri) loadProbe,
  required Future<void> Function() runApp,
  required List<int> Function(Uri) bytesFor,
}) async {
  if (!kDebugMode) {
    throw StateError('Offline covers require a debug test build');
  }
  final probe = Uri.https('fixture.invalid', '/in/rest/Thumb/image', {
    'id': 'p::usmarcdef_0001104917',
  });
  bytesFor(probe); // Also check the probe fixture is present before any load.
  var servedProbe = false;
  await withNetworkImageFixtures(
    () async {
      await loadProbe(probe).timeout(const Duration(seconds: 5));
      if (!servedProbe) {
        throw StateError('The offline cover client did not serve the probe');
      }
      await runApp();
    },
    bytesFor: (url) {
      final bytes = bytesFor(url);
      if (url == probe) servedProbe = true;
      return bytes;
    },
  );
}
