import 'dart:async';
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
  String name, {
  String dir = 'screenshots',
  double pixelRatio = 2,
}) async {
  // Laisse le temps de decoder les couvertures (vraie horloge).
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 400)),
  );
  await tester.pump();
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$dir/$name.png');
    await file.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

/// Sert les couvertures fictives de test/support/covers/ a la place du reseau.
/// L'identifiant du livre est lu dans l'URL (id=p::usmarcdef_0001104917).
R withFakeCovers<R>(R Function() body) => HttpOverrides.runZoned(
  body,
  createHttpClient: (_) => _CoverClient(_readCover),
);

/// Uses Flutter's per-image HTTP hook, independent of the current Zone.
Future<R> withNetworkImageFixtures<R>(
  Future<R> Function() body, {
  required List<int> Function(Uri) bytesFor,
}) async {
  final previous = debugNetworkImageHttpClientProvider;
  debugNetworkImageHttpClientProvider = () => _CoverClient(bytesFor);
  try {
    return await body();
  } finally {
    debugNetworkImageHttpClientProvider = previous;
  }
}

String? fixtureCoverId(Uri url) {
  final id = url.queryParameters['id'] ?? '';
  final seq = RegExp(r'(\d+)$').firstMatch(id)?.group(1) ?? '';
  return int.tryParse(seq)?.toString();
}

List<int> _readCover(Uri url) {
  final id = fixtureCoverId(url);
  final file = File('test/support/covers/$id.png');
  return file.existsSync() ? file.readAsBytesSync() : const [];
}

class _CoverClient implements HttpClient {
  _CoverClient(this.bytesFor);
  final List<int> Function(Uri) bytesFor;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _CoverRequest(bytesFor(url));
}

class _CoverRequest implements HttpClientRequest {
  _CoverRequest(this.data);
  final List<int> data;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  HttpHeaders get headers => _Headers();

  @override
  Future<HttpClientResponse> close() async =>
      _CoverResponse(data, data.isNotEmpty ? 200 : 404);
}

class _Headers implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _CoverResponse extends Stream<List<int>> implements HttpClientResponse {
  _CoverResponse(this.data, this._status);
  final List<int> data;
  final int _status;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  int get statusCode => _status;

  @override
  int get contentLength => data.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(data).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
}
