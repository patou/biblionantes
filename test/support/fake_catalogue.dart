import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Fausses reponses du catalogue (donnees inventees, aucune donnee reelle).
class FakeCatalogue implements HttpClientAdapter {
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
        },
      );
    }
    final q = options.queryParameters;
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
        body = {'login': '1234567890', 'token': 'demo', 'userid': 'u1'};
      case 'accountSummary':
        body = _summary;
      case 'accountPage':
        body = q['type'] == 'loans' ? _loans : _reservations;
      case 'resolveBySeqNo':
        body = {'resultSet': _books.map(_bookJson).toList()};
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
        _copy('Bibliothèque Luce Courville', 'Sorti', '19/12/2026'),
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

const _summary = {
  'subscriberId': '1234567890',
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

const _loans = {
  'items': [
    {
      'data': {
        'seqNo': '1104920',
        'documentNumber': 'doc1',
        'title': 'Mathilde et le grand voilier',
        'returnDate': '19/12/2026',
        'isRenewable': true,
      },
    },
    {
      'data': {
        'seqNo': '1104922',
        'documentNumber': 'doc2',
        'title': "Nantes, histoire d'un port",
        'returnDate': '02/01/2027',
        'isRenewable': false,
      },
    },
  ],
};

const _reservations = {
  'items': [
    {
      'data': {
        'seqNo': '1104918',
        'document': 'doc3',
        'title': "Les jardins de l'île",
        'resvDate': '01/12/2026',
        'rank': 2,
        'branch': {'desc': 'Médiathèque Jacques Demy', 'branchCode': 'MED'},
        'omnidexId': 'omni1',
        'statusCode': 'ReservationCard.RESV_NOT_AVAILABLE',
      },
    },
  ],
};
