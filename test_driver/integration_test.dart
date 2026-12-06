import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Enregistre les captures prises par integration_test dans screenshots/.
Future<void> main() async {
  await integrationDriver(
    onScreenshot:
        (String name, List<int> image, [Map<String, Object?>? args]) async {
          final file = File('screenshots/$name.png');
          await file.create(recursive: true);
          await file.writeAsBytes(image);
          return true;
        },
  );
}
