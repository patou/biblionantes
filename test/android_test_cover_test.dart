import 'dart:async';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/android_test_cover.dart';
import 'support/screens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('NetworkImage decodes the local Android cover without HTTP', () async {
    final imageUri = Uri.https('example.invalid', '/in/rest/Thumb/image');
    final served = <Uri>[];
    final result = await withFakeCovers(
      () async {
        final stream = NetworkImage(imageUri.toString())
            .resolve(ImageConfiguration.empty);
        final image = Completer<ImageInfo>();
        final listener = ImageStreamListener(
          (info, _) => image.complete(info),
          onError: image.completeError,
        );
        stream.addListener(listener);
        try {
          return await image.future;
        } finally {
          stream.removeListener(listener);
        }
      },
      coverBytes: (uri) {
        served.add(uri);
        return androidTestCover;
      },
    );
    addTearDown(result.dispose);
    expect(served, [imageUri]);
    expect(result.image.width, 40);
    expect(result.image.height, 60);
  });
}
