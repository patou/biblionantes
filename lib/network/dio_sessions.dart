import 'package:biblionantes/models/summery_account.dart';
import 'package:biblionantes/network/authentication_interceptor.dart';
import 'package:dio/dio.dart';

/// Owns separate transports for public requests and for each library card.
/// The caller's factory configures the clients and their cookie managers.
class DioSessions {
  DioSessions(this._createClient);

  final Dio Function() _createClient;
  final _cards = <String, Dio>{};
  final _authentication = <String, AuthenticationInterceptor>{};
  final _allocated = Expando<bool>();
  Dio? _publicClient;
  bool _disposed = false;

  Dio get publicClient => _publicClient ??= _allocate();

  Dio forCard(String cardNumber) => _cards.putIfAbsent(cardNumber, () {
    final client = _allocate();
    final interceptor = AuthenticationInterceptor(client, cardNumber);
    _authentication[cardNumber] = interceptor;
    client.interceptors.insert(0, interceptor);
    return client;
  });

  Dio forCardWithPassword(String cardNumber, String password) {
    final client = forCard(cardNumber);
    _authentication[cardNumber]!.setPassword(password);
    return client;
  }

  Future<AuthentInfo> authenticate(String cardNumber, String password) {
    forCardWithPassword(cardNumber, password);
    return _authentication[cardNumber]!.authenticate();
  }

  bool isCurrentCardClient(String cardNumber, Dio client) =>
      identical(_cards[cardNumber], client);

  Dio _allocate() {
    if (_disposed) throw StateError('Dio sessions have been disposed');
    final client = _createClient();
    if (_allocated[client] == true) {
      throw StateError(
        'The factory must return a fresh Dio client per session',
      );
    }
    _allocated[client] = true;
    return client;
  }

  void closeCard(String cardNumber) {
    _authentication.remove(cardNumber);
    _cards.remove(cardNumber)?.close(force: true);
  }

  void closeCards() {
    for (final client in _cards.values) {
      client.close(force: true);
    }
    _cards.clear();
    _authentication.clear();
  }

  void dispose() {
    _disposed = true;
    closeCards();
    _publicClient?.close(force: true);
    _publicClient = null;
  }
}
