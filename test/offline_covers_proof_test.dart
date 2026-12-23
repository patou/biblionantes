import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/android_covers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final png = File('test/support/covers/1104917.png').readAsBytesSync();
  final fixtures = androidCoverFixtures(
    encoded: jsonEncode({'1104917': base64Encode(png)}),
  );

  test('the cover probe decodes an original PNG across zones', () async {
    var appStarts = 0;
    await runAfterOfflineCoverProbe(
      bytesFor: fixtures,
      runApp: () async => appStarts++,
      loadProbe: (uri) async {
        final stream = Zone.current.fork().run(
          () => NetworkImage(uri.toString()).resolve(ImageConfiguration.empty),
        );
        final result = Completer<ImageInfo>();
        final listener = ImageStreamListener(
          (info, _) => result.complete(info),
          onError: result.completeError,
        );
        stream.addListener(listener);
        try {
          final image = await result.future;
          addTearDown(image.dispose);
          expect(image.image.width, 200);
          expect(image.image.height, 300);
          expect(fixtures(uri), orderedEquals(png));
        } finally {
          stream.removeListener(listener);
        }
      },
    );
    expect(appStarts, 1);
  });

  test(
    'without proof of the fake client the application does not start',
    () async {
      var appStarts = 0;
      await expectLater(
        runAfterOfflineCoverProbe(
          bytesFor: fixtures,
          runApp: () async => appStarts++,
          loadProbe: (_) async {}, // No request was served by the fake client.
        ),
        throwsStateError,
      );
      expect(appStarts, 0);
    },
  );

  test('missing PNGs abort before any image load or app start', () async {
    var appStarts = 0;
    var probeLoads = 0;
    expect(() => androidCoverFixtures(encoded: ''), throwsStateError);
    expect(() => androidCoverFixtures(encoded: '{}'), throwsStateError);
    final noProbeFixture = androidCoverFixtures(
      encoded: jsonEncode({'999': base64Encode(png)}),
    );
    await expectLater(
      runAfterOfflineCoverProbe(
        bytesFor: noProbeFixture,
        runApp: () async => appStarts++,
        loadProbe: (_) async => probeLoads++,
      ),
      throwsStateError,
    );
    expect(appStarts, 0);
    expect(probeLoads, 0);
  });
}
