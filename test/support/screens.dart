import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Charge Roboto et les icones Material du SDK Flutter : sans cela, flutter test
/// dessine le texte avec la police Ahem (des carres).
Future<void> loadRealFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? _guessFlutterRoot();
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> bytes(String name) async =>
      ByteData.sublistView(await File('$dir/$name').readAsBytes());
  final roboto = FontLoader('Roboto')
    ..addFont(bytes('Roboto-Regular.ttf'))
    ..addFont(bytes('Roboto-Medium.ttf'))
    ..addFont(bytes('Roboto-Bold.ttf'));
  await roboto.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(bytes('MaterialIcons-Regular.otf'));
  await icons.load();
}

String _guessFlutterRoot() {
  final exe = Platform.resolvedExecutable; // .../bin/cache/dart-sdk/bin/dart
  return File(exe).parent.parent.parent.parent.parent.path;
}

/// Memoire a la place de flutter_secure_storage (pas de plugin en flutter test).
void mockSecureStorage(TestWidgetsFlutterBinding binding) {
  final store = <String, String>{};
  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
    (call) async {
      final key = call.arguments is Map
          ? (call.arguments as Map)['key'] as String?
          : null;
      switch (call.method) {
        case 'write':
          store[key!] = (call.arguments as Map)['value'] as String;
          return null;
        case 'read':
          return store[key];
        case 'containsKey':
          return store.containsKey(key);
        case 'delete':
          store.remove(key);
          return null;
        case 'readAll':
          return store;
        case 'deleteAll':
          store.clear();
          return null;
      }
      return null;
    },
  );
}

/// Enregistre l'ecran dans screenshots/NOM.png.
Future<void> saveScreenshot(
  WidgetTester tester,
  GlobalKey key,
  String name,
) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('screenshots/$name.png');
    await file.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}
