import 'dart:typed_data';

import 'package:biblionantes/network/dio_sessions.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTransport implements HttpClientAdapter {
  var closed = false;

  @override
  void close({bool force = false}) => closed = true;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => throw StateError('These tests must not send any requests');
}

void main() {
  test('public and card transports have independent local state', () {
    final sessions = DioSessions(
      () => Dio()..httpClientAdapter = _FakeTransport(),
    );
    addTearDown(sessions.dispose);
    final public = sessions.publicClient;
    final first = sessions.forCard('00000000000001');
    final second = sessions.forCard('00000000000002');

    first.options.extra['local-state'] = 'first';
    expect(sessions.forCard('00000000000001'), same(first));
    expect(sessions.publicClient, same(public));
    expect(public.options.extra, isEmpty);
    expect(second.options.extra, isEmpty);
    expect(second, isNot(same(public)));
  });

  test('removing a card closes only that card and retires its client', () {
    final sessions = DioSessions(
      () => Dio()..httpClientAdapter = _FakeTransport(),
    );
    addTearDown(sessions.dispose);
    const login = '00000000000001';
    final public = sessions.publicClient.httpClientAdapter as _FakeTransport;
    final first = sessions.forCard(login);
    final firstTransport = first.httpClientAdapter as _FakeTransport;
    final second = sessions.forCard('00000000000002');
    final secondTransport = second.httpClientAdapter as _FakeTransport;

    expect(sessions.isCurrentCardClient(login, first), isTrue);
    sessions.closeCard(login);
    expect(firstTransport.closed, isTrue);
    expect(secondTransport.closed, isFalse);
    expect(public.closed, isFalse);
    expect(sessions.isCurrentCardClient(login, first), isFalse);
    expect(sessions.forCard(login), isNot(same(first)));

    sessions.dispose();
    expect(public.closed, isTrue);
    expect(secondTransport.closed, isTrue);
  });

  test('a shared factory client is rejected before reuse across scopes', () {
    final shared = Dio()..httpClientAdapter = _FakeTransport();
    final sessions = DioSessions(() => shared);
    addTearDown(sessions.dispose);
    const login = '00000000000001';
    expect(sessions.forCard(login), same(shared));
    expect(() => sessions.publicClient, throwsStateError);
    expect(() => sessions.forCard('00000000000002'), throwsStateError);
    sessions.closeCard(login);
    expect(() => sessions.forCard(login), throwsStateError);
  });
}
