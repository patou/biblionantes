import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

/// Fausses reponses du catalogue (donnees inventees, aucune donnee reelle).
class FakeCatalogue implements HttpClientAdapter {
  final rejectedLogins = <String>{};
  final failedAccountPages = <String>{};
  final invalidSessionPages = <String>{};
  final emptyAccountPages = <String>{};
  bool bindTokensToSession = false;
  bool failMetadata = false;
  int _nextSession = 0;
  final _sessionOwners = <String, String>{};
  static const _invalidSession = {
    'errorResponse': true,
    'code': 'INVALID_SESSION',
  };

  ResponseBody _error(int statusCode) => ResponseBody.fromString(
    '{}',
    statusCode,
    headers: {
      HttpHeaders.contentTypeHeader: ['application/json'],
    },
  );

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.contains('settings.js')) {
      return ResponseBody.fromString(
        '{"ckSite":"demo","mainsite":"demo"}',
        200,
        headers: {
          HttpHeaders.contentTypeHeader: ['text/javascript'],
          if (bindTokensToSession)
            HttpHeaders.setCookieHeader: [
              'JSESSIONID=fake-${++_nextSession}; Path=/',
            ],
        },
      );
    }
    final q = options.queryParameters;
    final cookie = options.headers[HttpHeaders.cookieHeader]?.toString();
    final user = _user(options);
    final wrongSession =
        bindTokensToSession &&
        (cookie == null || _sessionOwners[cookie] != user);
    final Object body;
    switch (options.path) {
      case 'search':
        body = {'resultSet': _books.map(_bookJson).toList()};
      case 'stockAvailabilityFor':
        body = {
          for (final b in _books) b.id: {'isAvailable': b.available},
        };
      case 'notice':
        body = q['aspect'] == 'Stock' ? _stock : _meta(q['id'] as String);
      case 'resolveArk':
        body = _info;
      case 'authenticate':
        final raw = options.data;
        final data = raw is String ? jsonDecode(raw) as Map : raw as Map;
        final login = data['username'] as String;
        if (rejectedLogins.contains(login)) return _error(401);
        if (bindTokensToSession && cookie == null) {
          body = _invalidSession;
          break;
        }
        if (cookie != null) _sessionOwners[cookie] = login;
        body = {
          'login': 'normalized-$login',
          'token': 'tok-$login',
          'userid': 'u-$login',
        };
      case 'accountSummary':
        body = wrongSession ? _invalidSession : _summary(user);
      case 'accountPage':
        if (wrongSession || invalidSessionPages.contains(user)) {
          body = _invalidSession;
          break;
        }
        if (emptyAccountPages.contains(user)) {
          body = {'items': []};
          break;
        }
        if (failedAccountPages.contains(user)) {
          body = {'trapLevel': 'Error'};
          break;
        }
        body = q['type'] == 'loans' ? _loans(user) : _reservations(user);
      case 'resolveBySeqNo':
        if (failMetadata) return _error(503);
        body = wrongSession
            ? _invalidSession
            : {'resultSet': _books.map(_bookJson).toList()};
      default:
        body = <String, Object?>{};
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        HttpHeaders.contentTypeHeader: ['application/json'],
      },
    );
  }
}

/// Le jeton fictif contient le numero de carte : chaque carte a ses donnees.
String _user(RequestOptions o) {
  final parts = '${o.headers['X-InMedia-Authorization']}'.split(' ');
  return parts.length > 1 ? parts[1].replaceFirst('tok-', '') : '';
}

String _date(int inDays) =>
    DateFormat('dd/MM/yyyy').format(DateTime.now().add(Duration(days: inDays)));

class _B {
  const _B(this.seq, this.title, this.author, this.type, this.available);
  final String seq;
  final String title;
  final String author;
  final String type;
  final bool available;
  String get id => 'p::usmarcdef_${seq.padLeft(10, '0')}';
}

const _books = [
  _B('1104917', 'Le dernier phare', 'Morvan, Élodie [Auteur]', 'Livres', true),
  _B(
    '1104918',
    "Les jardins de l'île",
    'Lemoine, Thomas [Auteur]',
    'Livres',
    false,
  ),
  _B(
    '1104919',
    'Voyage au bord de la Loire',
    'Garnier, Sophie [Auteur]',
    'Livres',
    true,
  ),
  _B(
    '1104920',
    'Mathilde et le grand voilier',
    'Renaud, Julie [Auteur]',
    'Livres',
    true,
  ),
  _B(
    '1104921',
    'Les contes du marais',
    'Lebrun, Hugo [Auteur]',
    'Livres',
    true,
  ),
  _B(
    '1104922',
    "Nantes, histoire d'un port",
    'Collectif [Auteur]',
    'Livres',
    false,
  ),
];

Map<String, Object?> _bookJson(_B b) => {
  'id': [
    {'value': b.id},
  ],
  'title': [
    {'value': b.title},
  ],
  'LocalNumber': [
    {'value': b.seq.padLeft(10, '0')},
  ],
  'zmatIndex': [
    {'value': b.type},
  ],
  'meta': {
    'creator': [
      {'value': b.author},
    ],
  },
  'imageSource_128': [
    {'value': '/in/rest/Thumb/image?id=${Uri.encodeComponent(b.id)}'},
  ],
};

Map<String, Object?> _meta(String id) {
  final b = _books.firstWhere((e) => e.id == id, orElse: () => _books.first);
  return {
    'summary': [
      {'name': 'ark', 'value': '73533/pf0001104917'},
      {'name': 'title', 'value': b.title},
      {'name': 'zmatIndex', 'value': b.type},
      {'name': 'LocalNumber', 'value': b.seq.padLeft(10, '0')},
      {'name': 'meta.creator', 'value': b.author, 'display': 'Auteur'},
      {
        'name': 'meta.publicationStatement',
        'value': 'Nantes : Éditions de la Loire, 2023',
        'display': 'Publication',
      },
      {'name': 'zmatDisplay', 'value': 'Livre', 'display': 'Type de document'},
      {
        'name': 'imageSource_128',
        'value': '/in/rest/Thumb/image?id=${Uri.encodeComponent(b.id)}',
      },
    ],
  };
}

Map<String, Object?> _copy(String branch, String stat, String? due) => {
  'data': {
    'branch_desc': branch,
    'subloca_desc': 'Jeunesse',
    'category_desc': 'Roman',
    'collection_desc': 'Fonds courant',
    'stat_desc': stat,
    'stat': stat == 'Disponible' ? 'IN' : 'OUT',
    'isReserved': 'false',
    'callnumber': 'R MAR',
    // ignore: use_null_aware_elements
    if (due != null) 'dueDate': due,
  },
};

final _stock = {
  'monographicCopies': [
    {
      'children': [
        _copy('Médiathèque Jacques Demy', 'Disponible', null),
        _copy('Bibliothèque Luce Courville', 'Sorti', _date(12)),
      ],
    },
  ],
};

const _info = {
  'collectionData': {
    'abstract': 'Sur une île battue par les vents, une gardienne de phare retrouve le journal de son grand-père.',
    'descriptionPhysical': '312 p. ; 21 cm',
    'noteTargetAudience': 'À partir de 12 ans',
    'subjectGeneral': 'Phares, Romans de mer',
  },
};

const _cardClaire = '1234567890';
const _cardLucas = '9876543210';

Map<String, Object?> _summary(String user) => user == _cardLucas
    ? {
        'subscriberId': _cardLucas,
        'firstName': 'Lucas',
        'lastName': 'Martin',
        'loanCount': 2,
        'resvCount': 1,
        'maxLoans': 10,
        'overdueLoans': 0,
        'subscriptionDate': '05/09/2024',
        'sex': 'M',
        'telephone': '0102030405',
        'emailAddress': 'lucas.martin@example.org',
        'address1': '12 rue des Halles',
        'address2': 'Nantes',
        'postalCode': '44000',
        'expiryDate': '04/09/2027',
      }
    : {
        'subscriberId': _cardClaire,
        'firstName': 'Claire',
        'lastName': 'Martin',
        'loanCount': 2,
        'resvCount': 1,
        'maxLoans': 20,
        'overdueLoans': 0,
        'subscriptionDate': '01/09/2024',
        'sex': 'F',
        'telephone': '0102030405',
        'emailAddress': 'claire.martin@example.org',
        'address1': '12 rue des Halles',
        'address2': 'Nantes',
        'postalCode': '44000',
        'expiryDate': '31/08/2027',
      };

Map<String, Object?> _loan(
  String seq,
  String doc,
  String title,
  int inDays,
  bool renewable,
) => {
  'data': {
    'seqNo': seq,
    'documentNumber': doc,
    'title': title,
    'returnDate': _date(inDays),
    'isRenewable': renewable,
  },
};

Map<String, Object?> _loans(String user) => {
  'items': user == _cardLucas
      ? [
          _loan('1104921', 'doc3', 'Les contes du marais', 4, true),
          _loan('1104917', 'doc4', 'Le dernier phare', 19, false),
        ]
      : [
          _loan('1104920', 'doc1', 'Mathilde et le grand voilier', 4, true),
          _loan('1104922', 'doc2', "Nantes, histoire d'un port", 26, false),
        ],
};

Map<String, Object?> _reservations(String user) => {
  'items': [
    {
      'data': {
        'seqNo': user == _cardLucas ? '1104919' : '1104918',
        'document': user == _cardLucas ? 'doc6' : 'doc5',
        'title': user == _cardLucas
            ? 'Voyage au bord de la Loire'
            : "Les jardins de l'île",
        'resvDate': _date(-5),
        'rank': 2,
        'branch': {'desc': 'Médiathèque Jacques Demy', 'branchCode': 'MED'},
        'omnidexId': 'omni1',
        'statusCode': 'ReservationCard.RESV_NOT_AVAILABLE',
      },
    },
  ],
};
