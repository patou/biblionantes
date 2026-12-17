import 'dart:async';

import 'package:biblionantes/models/book.dart';
import 'package:biblionantes/models/loansbook.dart';
import 'package:biblionantes/models/reservation.dart';
import 'package:biblionantes/models/reservationsbook.dart';
import 'package:biblionantes/models/summery_account.dart';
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
  final Dio client;
  final _controller = StreamController<List<LibraryCard>>();
  final _storage = const FlutterSecureStorage();
  static const String separator = "\x01";

  LibraryCardRepository({required this.client});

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
    print(saved.join(","));
    _storage.write(key: accountsListSharedPref, value: saved.join(separator));
  }

  List<LibraryCard> accounts = [];

  Map<String, String> tokens = {};
  String? lastToken;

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

  Future<AuthentInfo> refreshAccountToken(String login, String pass) async {
    final response = await client.post(
      'authenticate',
      data: {
        "username": login,
        "password": pass,
        "birthdate": pass,
        "locale": "fr",
      },
    );

    if (response.statusCode != 200) {
      return Future.error(
        AuthenticateException(
          'error occurred when authenticate: ${response.statusCode}',
        ),
      );
    }
    AuthentInfo authentInfo = AuthentInfo.fromJson(response.data);
    if (authentInfo.token.isEmpty) {
      throw AuthenticateException('missing token');
    }
    lastToken = authentInfo.token;
    tokens[authentInfo.login] = authentInfo.token;
    return authentInfo;
  }

  Future<void> refreshTokens() async {
    if (lastToken == null) {
      await Future.any(
        accounts.map(
          (accounts) => refreshAccountToken(accounts.login, accounts.password),
        ),
      );
    }
  }

  Future<SummeryAccount> loadSummaryAccount(LibraryCard libraryCard) async {
    if (!tokens.containsKey(libraryCard.login) ||
        tokens[libraryCard.login]!.isNotEmpty) {
      await refreshAccountToken(libraryCard.login, libraryCard.password);
    }
    final response = await client.get(
      'accountSummary',
      queryParameters: {'locale': 'fr'},
      options: Options(
        headers: {'Authorization': 'Bearer ${tokens[libraryCard.login]}'},
      ),
    );
    if (response.statusCode != 200) {
      tokens.remove(libraryCard.userId);
      return Future.error(
        AuthenticateException(
          'error occurred when authenticate: ${response.statusCode}',
        ),
      );
    }
    return SummeryAccount.fromJson(response.data);
  }

  Future<void> removeLibraryCard(LibraryCard libraryCard) async {
    accounts.remove(libraryCard);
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
    print("load ${account.name} ${account.login}");
    if (!tokens.containsKey(account.login) ||
        tokens[account.login]!.isNotEmpty) {
      print("refresh token ${account.login}");
      await refreshAccountToken(account.login, account.password);
    }
    final response = await client.get(
      'accountPage',
      queryParameters: {
        'locale': 'fr',
        'type': 'loans',
        'pageNo': '1',
        'pageSize': '15',
      },
      options: Options(
        headers: {'Authorization': 'Bearer ${tokens[account.login]}'},
      ),
    );
    if (response.statusCode != 200) {
      tokens.remove(account.userId);
      return Future.error(
        AuthenticateException(
          'error occurred when authenticate: ${response.statusCode}',
        ),
      );
    }
    return _extractAccountPageItems(response.data)
        .map<LoansBook>(
          (json) => LoansBook.fromJson(
            json as Map<String, dynamic>,
            account.name,
            account.login,
          ),
        )
        .toList();
  }

  List<dynamic> _extractAccountPageItems(dynamic responseData) {
    if (responseData is Map) {
      if (responseData['trapLevel'] == 'Error') {
        throw AuthenticateException('unable to load card');
      }
      return (responseData['items'] as List?) ?? [];
    }
    if (responseData is List) {
      if (responseData.isNotEmpty &&
          responseData.first is Map &&
          (responseData.first as Map).containsKey('items')) {
        return responseData
            .expand((page) => ((page as Map)['items'] as List?) ?? [])
            .toList();
      }
      return responseData;
    }
    return [];
  }

  Future<CardListResult<ReservationsBook>> loadReservationsList() =>
      _loadForCards(loadReservationsListByAccount);

  Future<List<ReservationsBook>> loadReservationsListByAccount(
    LibraryCard account,
  ) async {
    print("load reservations ${account.name} ${account.login}");
    if (!tokens.containsKey(account.login) ||
        tokens[account.login]!.isNotEmpty) {
      print("refresh token ${account.login}");
      await refreshAccountToken(account.login, account.password);
    }
    final response = await client.get(
      'accountPage',
      queryParameters: {
        'locale': 'fr',
        'type': 'reservations',
        'pageNo': '1',
        'pageSize': '15',
      },
      options: Options(
        headers: {'Authorization': 'Bearer ${tokens[account.login]}'},
      ),
    );
    if (response.statusCode != 200) {
      tokens.remove(account.userId);
      return Future.error(
        AuthenticateException(
          'error occurred when authenticate: ${response.statusCode}',
        ),
      );
    }
    return _extractAccountPageItems(response.data)
        .map<ReservationsBook>(
          (json) => ReservationsBook.fromJson(
            json as Map<String, dynamic>,
            account.name,
            account.login,
          ),
        )
        .toList();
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
    await refreshTokens();
    final response = await client.post(
      'resolveBySeqNo',
      data: {"locale": "fr", "ids": ids.join(",")},
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: {
          // Le token attend le token d'authentification plus un autre ID, qui ne semble pas utilisé.
          'X-InMedia-Authorization': 'Bearer $lastToken 3',
        },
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

  void dispose() => _controller.close();

  Future<bool> renewBook(String account, String documentNumber) async {
    final response = await client.get(
      'renewLoan',
      queryParameters: {'documentId': documentNumber},
      options: Options(headers: {'Authorization': 'Bearer ${tokens[account]}'}),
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
    final response = await client.get(
      'cancelReservation',
      queryParameters: {
        'seqNo': seqNo,
        'pickupBranch': branchCode,
        'omnidexId': omnidexId,
      },
      options: Options(headers: {'Authorization': 'Bearer ${tokens[account]}'}),
    );
    if (response.statusCode != 200) {
      print("error cancelReservationBook");
      return false;
    }
    return response.data as bool;
  }

  Future<List<ReservationChoices>> reservationChoices(String bookId) async {
    await refreshTokens();
    final response = await client.get(
      'reservationChoices',
      queryParameters: {'id': bookId, 'locale': 'fr'},
      options: Options(
        headers: {
          'X-InMedia-Authorization': 'Bearer $lastToken 3', // The header is not the same and not work if there are not 2 tokens with defined value for the second one
        },
      ),
    );
    if (response.statusCode != 200) {
      print("error");
      return Future.error(
        AuthenticateException(
          'error occurred when get reservation choices: ${response.statusCode}',
        ),
      );
    }
    return response.data['branchList']
        .map<ReservationChoices>((json) => ReservationChoices.fromJson(json))
        .toList();
  }

  Future<bool> reserveBook(
    String account,
    String location,
    String documentId,
  ) async {
    final response = await client.get(
      'makeReservation',
      queryParameters: {'id': documentId, 'branch': location, 'locale': 'fr'},
      options: Options(headers: {'Authorization': 'Bearer ${tokens[account]}'}),
    );
    if (response.statusCode != 200 || response.data['errorReponse'] != null) {
      print("error ${response.data['error']}");
      return Future.error(response.data['error']);
    }
    return response.data['errorCode'] == "SUCCESS";
  }
}
