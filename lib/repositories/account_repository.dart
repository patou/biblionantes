import 'dart:async';

import 'package:biblionantes/models/book.dart';
import 'package:biblionantes/models/loansbook.dart';
import 'package:biblionantes/models/reservation.dart';
import 'package:biblionantes/models/reservationsbook.dart';
import 'package:biblionantes/models/summery_account.dart';
import 'package:biblionantes/network/dio_sessions.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthenticateException implements Exception {
  final dynamic _message;
  final _prefix = 'Error during HTTP call: ';

  AuthenticateException([this._message]);

  @override
  String toString() {
    return "$_prefix$_message";
  }
}

class CardListResult<T> {
  CardListResult(Iterable<T> items, Iterable<String> failedCardNames)
    : items = List.unmodifiable(items),
      failedCardNames = List.unmodifiable(failedCardNames);

  final List<T> items;
  final List<String> failedCardNames;
}

class LibraryCardRepository {
  static const String accountsListSharedPref = "biblionantes.accounts";
  final DioSessions _sessions;
  final _refreshes = <String, Future<AuthentInfo>>{};
  final _tokens = <String, String>{};
  final _controller = StreamController<List<LibraryCard>>();
  final _storage = const FlutterSecureStorage();
  static const String separator = "\x01";

  LibraryCardRepository({required Dio Function() createClient})
    : this.withSessions(DioSessions(createClient));

  LibraryCardRepository.withSessions(this._sessions);

  // A card's token must stay with the client that owns its session cookie.
  Dio _clientFor(String login) => _sessions.forCard(login);

  Future<void> loadLibraryCards() async {
    accounts = [];
    if (await _storage.containsKey(key: accountsListSharedPref)) {
      var accountListsString = await _storage.read(key: accountsListSharedPref);
      if (accountListsString != null) {
        accounts = accountListsString
            .split(separator)
            .map((str) => LibraryCard.fromSharedPref(str))
            .toList();
      }
    }
    _controller.add(accounts);
  }

  Future<void> saveLibraryCards() async {
    List<String> saved = accounts
        .map<String>((e) => e.toSharedPref())
        .toList(growable: false);
    _storage.write(key: accountsListSharedPref, value: saved.join(separator));
  }

  List<LibraryCard> accounts = [];

  Stream<List<LibraryCard>> getLibraryCards() async* {
    await loadLibraryCards();
    yield* _controller.stream;
  }

  Future<AuthentInfo> addLibraryCards(
    String name,
    String login,
    String pass,
  ) async {
    AuthentInfo authentInfo = await refreshAccountToken(login, pass);
    accounts.add(
      LibraryCard(
        login: login,
        password: pass,
        userId: authentInfo.userId,
        name: name,
      ),
    );
    await saveLibraryCards();
    _controller.add(accounts);
    return authentInfo;
  }

  Future<AuthentInfo> refreshAccountToken(String login, String pass) =>
      _refreshes.putIfAbsent(
        login,
        () => _authenticate(login, pass).whenComplete(() {
          _refreshes.remove(login);
        }),
      );

  Future<AuthentInfo> _authenticate(String login, String pass) async {
    final client = _clientFor(login);
    _tokens.remove(login);
    final response = await client.post(
      'authenticate',
      data: {
        "username": login,
        "password": pass,
        "birthdate": "",
        "locale": "fr",
      },
    );
    _checkAccountResponse(response);
    final auth = AuthentInfo.fromJson(response.data);
    if (auth.token.isEmpty) throw AuthenticateException('missing token');
    if (_sessions.isCurrentCardClient(login, client)) {
      _tokens[login] = auth.token;
    }
    return auth;
  }

  void _checkAccountResponse(Response<dynamic> response) {
    if (response.statusCode != 200) {
      throw AuthenticateException('HTTP ${response.statusCode}');
    }
    _checkAccountPayload(response.data);
  }

  void _checkAccountPayload(dynamic data, {bool checkTrapLevel = false}) {
    if (data is Map &&
        (data['errorResponse'] == true ||
            (checkTrapLevel && data['trapLevel'] == 'Error'))) {
      throw AuthenticateException('unable to load card');
    }
  }

  Options _authorization(String token) =>
      Options(headers: {'Authorization': 'Bearer $token'});

  Future<SummeryAccount> loadSummaryAccount(LibraryCard card) async {
    final client = _clientFor(card.login);
    final auth = await refreshAccountToken(card.login, card.password);
    final response = await client.get(
      'accountSummary',
      queryParameters: {'locale': 'fr'},
      options: _authorization(auth.token),
    );
    _checkAccountResponse(response);
    return SummeryAccount.fromJson(response.data);
  }

  Future<void> removeLibraryCard(LibraryCard libraryCard) async {
    accounts.remove(libraryCard);
    _tokens.remove(libraryCard.login);
    _sessions.closeCard(libraryCard.login);
    await saveLibraryCards();
    _controller.add(accounts);
  }

  Future<CardListResult<T>> _loadForCards<T>(
    Future<List<T>> Function(LibraryCard) load,
  ) async {
    final results = await Future.wait(
      accounts.map((account) async {
        try {
          return (items: await load(account), failedCardName: null);
        } catch (_) {
          return (items: <T>[], failedCardName: account.name);
        }
      }),
    );
    return CardListResult(
      results.expand((result) => result.items),
      results.map((result) => result.failedCardName).nonNulls,
    );
  }

  Future<CardListResult<LoansBook>> loadLoansList() =>
      _loadForCards(loadLoansListByAccount);

  Future<List<LoansBook>> loadLoansListByAccount(LibraryCard account) async {
    final items = await _loadAccountPage(account, 'loans');
    return items
        .map(
          (json) => LoansBook.fromJson(
            json as Map<String, dynamic>,
            account.name,
            account.login,
          ),
        )
        .toList();
  }

  Future<CardListResult<ReservationsBook>> loadReservationsList() =>
      _loadForCards(loadReservationsListByAccount);

  Future<List<ReservationsBook>> loadReservationsListByAccount(
    LibraryCard account,
  ) async {
    final items = await _loadAccountPage(account, 'reservations');
    return items
        .map(
          (json) => ReservationsBook.fromJson(
            json as Map<String, dynamic>,
            account.name,
            account.login,
          ),
        )
        .toList();
  }

  Future<List<dynamic>> _loadAccountPage(
    LibraryCard account,
    String type,
  ) async {
    final client = _clientFor(account.login);
    final auth = await refreshAccountToken(account.login, account.password);
    final response = await client.get(
      'accountPage',
      queryParameters: {
        'locale': 'fr',
        'type': type,
        'pageNo': '1',
        'pageSize': '15',
      },
      options: _authorization(auth.token),
    );
    _checkAccountResponse(response);
    return _extractAccountPageItems(response.data);
  }

  List<dynamic> _extractAccountPageItems(dynamic data) {
    _checkAccountPayload(data, checkTrapLevel: true);
    if (data is Map && data['items'] is List) return data['items'] as List;
    if (data is List) {
      for (final entry in data) {
        _checkAccountPayload(entry, checkTrapLevel: true);
      }
      if (data.isNotEmpty &&
          data.first is Map &&
          (data.first as Map).containsKey('items')) {
        return data.expand((page) => (page as Map)['items'] as List).toList();
      }
      return data;
    }
    throw const FormatException('Invalid account page response');
  }

  Future<List<LoansBook>> resolveBook(List<LoansBook> books) async {
    if (books.isEmpty) {
      return [];
    }
    final data = await _tryResolveListMetadata(books.map((e) => e.seqNo));
    if (data == null) {
      return books;
    }
    return books.map((loadBook) {
      Book? book = data[loadBook.id];
      return book != null ? loadBook.copyFromBook(book) : loadBook;
    }).toList();
  }

  Future<List<ReservationsBook>> resolveReservableBook(
    List<ReservationsBook> books,
  ) async {
    if (books.isEmpty) {
      return [];
    }
    final data = await _tryResolveListMetadata(books.map((e) => e.seqNo));
    if (data == null) {
      return books;
    }
    return books.map((loadBook) {
      Book? book = data[loadBook.id];
      return book != null ? loadBook.copyFromBook(book) : loadBook;
    }).toList();
  }

  Future<Map<String, Book>?> _tryResolveListMetadata(
    Iterable<String> ids,
  ) async {
    try {
      return await resolveBookBySeqNos(ids);
    } catch (_) {
      // Covers and catalogue metadata are optional; keep the account items.
      return null;
    }
  }

  Future<Map<String, Book>?> resolveBookBySeqNos(Iterable<String> ids) async {
    // Metadata is optional. Keep the chosen token with its own client.
    final session = _tokens.entries.firstOrNull;
    if (session == null) return null;
    final response = await _clientFor(session.key).post(
      'resolveBySeqNo',
      data: {"locale": "fr", "ids": ids.join(",")},
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: {'X-InMedia-Authorization': 'Bearer ${session.value} 3'},
      ),
    );
    if (response.statusCode != 200 || response.data['resultSet'] == null) {
      print("error");
      return null;
    }
    Map<String, Book> data = Map.fromIterable(
      response.data['resultSet']
          .map<Book>((json) => Book.fromJson(json))
          .toList(),
      key: (book) => book.id,
    );
    return data;
  }

  void dispose() {
    _sessions.closeCards();
    _tokens.clear();
    unawaited(_controller.close());
  }

  Future<bool> renewBook(String account, String documentNumber) async {
    final token = _tokens[account];
    if (token == null) return false;
    final response = await _clientFor(account).get(
      'renewLoan',
      queryParameters: {'documentId': documentNumber},
      options: _authorization(token),
    );
    if (response.statusCode != 200 || response.data['extended'] == null) {
      print("error renewBook");
      return false;
    }
    return response.data['extended'] as bool;
  }

  Future<bool> cancelReservationBook(
    String account,
    String seqNo,
    String branchCode,
    String omnidexId,
  ) async {
    final token = _tokens[account];
    if (token == null) return false;
    final response = await _clientFor(account).get(
      'cancelReservation',
      queryParameters: {
        'seqNo': seqNo,
        'pickupBranch': branchCode,
        'omnidexId': omnidexId,
      },
      options: _authorization(token),
    );
    if (response.statusCode != 200) {
      print("error cancelReservationBook");
      return false;
    }
    return response.data as bool;
  }

  Future<List<ReservationChoices>> reservationChoices(
    String bookId,
    LibraryCard card,
  ) async {
    final client = _clientFor(card.login);
    final auth = await refreshAccountToken(card.login, card.password);
    final response = await client.get(
      'reservationChoices',
      queryParameters: {'id': bookId, 'locale': 'fr'},
      options: Options(headers: {'Authorization': 'Bearer ${auth.token}'}),
    );
    final data = response.data;
    if (response.statusCode != 200 ||
        data is! Map ||
        data['branchList'] is! List) {
      throw const FormatException('Invalid response for reservation choices');
    }
    return (data['branchList'] as List)
        .map(
          (json) => ReservationChoices.fromJson(json as Map<String, dynamic>),
        )
        .toList();
  }

  Future<bool> reserveBook(
    String account,
    String location,
    String documentId,
  ) async {
    final token = _tokens[account];
    if (token == null) return false;
    final response = await _clientFor(account).get(
      'makeReservation',
      queryParameters: {'id': documentId, 'branch': location, 'locale': 'fr'},
      options: _authorization(token),
    );
    if (response.statusCode != 200 || response.data['errorReponse'] != null) {
      return Future.error(response.data['error']);
    }
    return response.data['errorCode'] == "SUCCESS";
  }
}
