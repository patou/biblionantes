import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:biblionantes/bloc/library_card/library_card_bloc.dart';
import 'package:biblionantes/diagnostics.dart';
import 'package:biblionantes/main.dart' as app;
import 'package:biblionantes/repositories/account_repository.dart';
import 'package:biblionantes/repositories/inmedia_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:firebase_crashlytics_platform_interface/test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

const _login = '00001234567890';
const _password = 'fictitious-password';
const _session = 'fictitious-session';
const _bearer = 'fictitious-bearer-token';

class _CatalogueAdapter implements HttpClientAdapter {
  String? sentCookie;
  String? sentPassword;
  String? sentAuthorization;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.endsWith('settings.js')) {
      return ResponseBody.fromString(
        '{"ckSite":"test","mainsite":"test"}',
        200,
        headers: {
          HttpHeaders.setCookieHeader: ['JSESSIONID=$_session; Path=/; Secure'],
        },
      );
    }
    sentCookie = options.headers[HttpHeaders.cookieHeader] as String?;
    switch (options.path) {
      case 'authenticate':
        sentPassword =
            (jsonDecode(options.data as String) as Map)['password'] as String?;
        return _json({
          'login': _login,
          'token': _bearer,
          'userid': 'test-user',
        });
      case 'accountSummary':
        sentAuthorization =
            options.headers['X-InMedia-Authorization'] as String?;
        return _json({});
      default:
        throw StateError('Unexpected fake catalogue request');
    }
  }

  ResponseBody _json(Map<String, Object> data) => ResponseBody.fromString(
    jsonEncode(data),
    200,
    headers: {
      HttpHeaders.contentTypeHeader: ['application/json'],
    },
  );
}

DioException _fakeError(RequestOptions request) => DioException(
  requestOptions: request,
  response: Response<Object>(
    requestOptions: request,
    statusCode: 401,
    data: {'echo': _password},
  ),
  type: DioExceptionType.badResponse,
  message: 'Fake error with password $_password',
  error: 'Fake session $_session',
);

class _FirebaseApp extends MockFirebaseApp {
  @override
  Future<List<CoreInitializeResponse>> initializeCore() async {
    final defaults = await super.initializeCore();
    return [
      CoreInitializeResponse(
        name: defaults.single.name,
        options: defaults.single.options,
        pluginConstants: {
          'plugins.flutter.io/firebase_crashlytics': {
            'isCrashlyticsCollectionEnabled': true,
          },
        },
      ),
    ];
  }
}

class _CrashlyticsRecorder implements TestFirebaseCrashlyticsHostApi {
  final report = Completer<RecordErrorRequest>();

  @override
  Future<void> recordError(RecordErrorRequest request) async {
    report.complete(request);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<List<String>> _capturePrints(Future<void> Function() action) async {
  final lines = <String>[];
  await runZoned(
    action,
    zoneSpecification: ZoneSpecification(
      print: (_, _, _, line) => lines.add(line),
    ),
  );
  return lines;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('sends fake credentials and cookie without printing them', () async {
    final adapter = _CatalogueAdapter();
    final original = app.dio;
    final dio = createCatalogueDio(adapter: adapter);
    app.dio = dio;
    final repo = LibraryCardRepository(client: dio);
    addTearDown(() {
      repo.dispose();
      dio.close();
      app.dio = original;
    });

    final lines = await _capturePrints(() async {
      app.BiblioNantesApp(); // The old HTTP logger was attached here.
      await repo.addLibraryCards('Carte fictive', _login, _password);
      await repo.loadSummaryAccount(repo.accounts.single);
    });

    expect(adapter.sentPassword, _password);
    expect(adapter.sentCookie, 'JSESSIONID=$_session');
    expect(adapter.sentAuthorization, startsWith('Bearer $_bearer '));
    final stored = await const FlutterSecureStorage().read(
      key: LibraryCardRepository.accountsListSharedPref,
    );
    expect(stored, contains(_password));
    for (final secret in [_login, _password, _session, _bearer]) {
      expect(lines.join('\n'), isNot(contains(secret)));
    }
  });

  test('failed card add sends only safe metadata to Crashlytics', () async {
    TestFirebaseCoreHostApi.setUp(_FirebaseApp());
    final recorder = _CrashlyticsRecorder();
    TestFirebaseCrashlyticsHostApi.setUp(recorder);
    addTearDown(() {
      TestFirebaseCoreHostApi.setUp(null);
      TestFirebaseCrashlyticsHostApi.setUp(null);
    });
    await Firebase.initializeApp();

    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers[HttpHeaders.cookieHeader] = 'JSESSIONID=$_session';
          handler.reject(_fakeError(options));
        },
      ),
    );
    addTearDown(dio.close);

    const diagnostic = 'DioException (badResponse) HTTP 401';
    final lines = await _capturePrints(() async {
      final bloc = LibraryCardBloc(
        accountRepository: LibraryCardRepository(client: dio),
      );
      try {
        final error = bloc.stream.firstWhere(
          (s) => s is AddLibraryCardStateError,
        );
        bloc.add(
          AddLibraryCardEvent(
            name: 'Carte fictive',
            login: _login,
            pass: _password,
          ),
        );
        expect((await error as AddLibraryCardStateError).error, diagnostic);
        final report = await recorder.report.future;
        expect(report.exception, diagnostic);
        expect(report.reason, 'onAddLibraryCardEvent');
        expect(report.information, isEmpty);
      } finally {
        await bloc.close();
      }
    });
    expect(lines, contains(diagnostic));
    for (final secret in [_login, _password, _session]) {
      expect(lines.join('\n'), isNot(contains(secret)));
    }
  });

  test('framework diagnostics drop sensitive HTTP exception details', () {
    final stack = StackTrace.current;
    final original = FlutterErrorDetails(
      exception: _fakeError(RequestOptions(data: {'password': _password})),
      context: ErrorDescription(_password),
      informationCollector: () => [ErrorDescription(_session)],
      stack: stack,
    );
    final safe = safeFlutterErrorDetails(original);
    expect(safe.exception, 'DioException (badResponse) HTTP 401');
    expect(safe.stack, same(stack));
    expect(safe.context, isNull);
    expect(safe.informationCollector, isNull);
  });
}
