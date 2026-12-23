import 'package:dio/dio.dart';

/// Owns separate transports for public requests and for each library card.
/// The caller's factory configures the clients; this class does not send requests.
class DioSessions {
  DioSessions(this._createClient);

  final Dio Function() _createClient;
  final _cards = <String, Dio>{};
  final _allocated = Expando<bool>();
  Dio? _publicClient;
  bool _disposed = false;

  Dio get publicClient => _publicClient ??= _allocate();

  Dio forCard(String cardNumber) => _cards.putIfAbsent(cardNumber, _allocate);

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
    _cards.remove(cardNumber)?.close(force: true);
  }

  void closeCards() {
    for (final client in _cards.values) {
      client.close(force: true);
    }
    _cards.clear();
  }

  void dispose() {
    _disposed = true;
    closeCards();
    _publicClient?.close(force: true);
    _publicClient = null;
  }
}
