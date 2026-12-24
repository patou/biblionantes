import 'package:biblionantes/models/date_parsing.dart';
import 'package:biblionantes/models/book.dart';
import 'package:biblionantes/network/authentication_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

class FetchDataException implements Exception {
  final dynamic _message;
  final _prefix = 'Error during HTTP call: ';

  FetchDataException([this._message]);

  @override
  String toString() {
    return "$_prefix$_message";
  }
}

@immutable
class SearchRepository {
  final Dio client;

  const SearchRepository({required this.client});

  Future<List<Book>> search(
    String search, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final response = await client.post(
      'search',
      data: {
        "query": [search],
        "queryid": "NONE",
        "sf": "*",
        "includeFacets": false,
        "pageSize": pageSize,
        "pageNo": page,
        "locale": "fr",
      },
      options: Options(extra: {cardNumberExtra: null}),
    );
    if (response.statusCode != 200) {
      print("error");
      return Future.error(
        FetchDataException(
          'error occurred when search books: {$response.statusCode}',
        ),
      );
    }

    final resultSet = response.data['resultSet'];
    if (resultSet == null) {
      return [];
    }
    var list = resultSet.map<Book>((json) => Book.fromJson(json)).toList();
    return list;
  }

  Future<List<Book>> searchAvailability(List<Book> books) async {
    final ids = books.map((e) => e.id).join(",");
    final response = await client.get(
      'stockAvailabilityFor',
      queryParameters: {"iids": ids},
      options: Options(extra: {cardNumberExtra: null}),
    );
    if (response.statusCode != 200) {
      print("error");
      return books;
    }
    return books.map((book) {
      bool? available = response.data[book.id]?['isAvailable'];
      return book.copyWith(available: available);
    }).toList();
  }

  Future<BookDetail> detail(String id) async {
    final response = await client.get(
      'notice',
      queryParameters: {'id': id, 'aspect': 'Meta'},
      options: Options(extra: {cardNumberExtra: null}),
    );
    if (response.statusCode != 200) {
      print("error");
      return Future.error(
        FetchDataException(
          'error occurred when get meta : {$response.statusCode}',
        ),
      );
    }
    Map<String, Map<String, dynamic>> summary = Map.fromIterable(
      response.data['summary'],
      key: (json) => json['name'],
    );
    var creators = List.from(response.data['summary'])
        .where((item) => item['name'] == 'meta.creator')
        .toList();
    var book = Book(
      id: id,
      ark: summary['ark']?['value'],
      title: summary['title']?['value'],
      type: summary['zmatIndex']?['value'],
      localNumber: summary['LocalNumber']?['value'],
      creators: creators.map((item) => item['value']).join(', '),
      imageURL:
          'https://catalogue-bibliotheque.nantes.fr${summary['imageSource_128']?['value']}',
    );
    var details = <Detail>[];
    if (creators.isNotEmpty) {
      details.addAll(
        creators
            .map(
              (item) => Detail(
                display: item['display'],
                value: item['value'],
                icon: Icons.person,
                order: 1,
              ),
            )
            .toList(),
      );
    }
    if (summary['meta.publicationStatement'] != null) {
      details.add(
        Detail(
          display: summary['meta.publicationStatement']?['display'],
          value: summary['meta.publicationStatement']?['value'],
          icon: Icons.publish,
          order: 3,
        ),
      );
    }
    if (summary['zmatDisplay'] != null) {
      details.add(
        Detail(
          display: summary['zmatDisplay']?['display'],
          value: summary['zmatDisplay']?['value'],
          icon: Icons.functions,
          order: 3,
        ),
      );
    }
    return BookDetail(book: book, details: details);
  }

  Future<List<Detail>> info(String ark) async {
    final response = await client.get(
      'resolveArk',
      queryParameters: {'ark': ark},
      options: Options(extra: {cardNumberExtra: null}),
    );
    if (response.statusCode != 200) {
      print("error");
      return Future.error(
        FetchDataException(
          'error occurred when get info on book: {$response.statusCode}',
        ),
      );
    }
    var details = <Detail>[];
    if (response.data['collectionData'] != null) {
      final data = response.data['collectionData'];
      final abstractText = _extractCaptionText(data['abstract']);
      if (abstractText != null) {
        details.add(Detail(display: "Résumé", value: abstractText, order: 0));
      }
      final descriptionText = _extractCaptionText(data['descriptionPhysical']);
      if (descriptionText != null) {
        details.add(
          Detail(
            display: "Description",
            value: descriptionText,
            icon: Icons.format_size,
            order: 5,
          ),
        );
      }
      final audienceText = _extractCaptionText(data['noteTargetAudience']);
      if (audienceText != null) {
        details.add(
          Detail(
            display: "Public concerné",
            value: audienceText,
            icon: Icons.child_care,
            order: 4,
          ),
        );
      }
      final seriesText = _extractCaptionText(
        data['relationSet'] ?? data['relationSetLevel'],
      );
      if (seriesText != null) {
        details.add(
          Detail(
            display: "Titre de la série",
            value: seriesText,
            icon: Icons.format_list_numbered,
            order: 3,
          ),
        );
      }
      final subjectText = _extractCaptionText(data['subjectGeneral']);
      if (subjectText != null) {
        details.add(
          Detail(
            display: "Sujet",
            value: subjectText,
            icon: Icons.subject,
            order: 3,
          ),
        );
      }
    }
    return details;
  }

  String? _extractCaptionText(dynamic value) {
    if (value == null) return null;
    if (value is String) return value.isEmpty ? null : value;
    if (value is Map) {
      final caption = value['DocumentCaption'] ?? value['Answer'];
      return _extractCaptionText(caption);
    }
    if (value is List) {
      final items = value.map(_extractCaptionText).whereType<String>().toList();
      return items.isEmpty ? null : items.join(', ');
    }
    return value.toString();
  }

  Future<List<Stock>> stock(String id) async {
    final response = await client.get(
      'notice',
      queryParameters: {'id': id, 'aspect': 'Stock', 'locale': 'fr'},
      options: Options(extra: {cardNumberExtra: null}),
    );
    if (response.statusCode != 200) {
      print("error");
      return Future.error(
        FetchDataException(
          'error occurred when search books: {$response.statusCode}',
        ),
      );
    }
    var result = <Stock>[];
    if (response.data['monographicCopies'] != null) {
      response.data['monographicCopies'].forEach(
        (element) => element['children'].forEach((item) {
          result.add(
            Stock(
              branch: item['data']['branch_desc'] ?? "",
              subloca: item['data']['subloca_desc'] ?? "",
              category: item['data']['category_desc'] ?? "",
              collection: item['data']['collection_desc'] ?? "",
              status: item['data']['stat_desc'] ?? "",
              stat: item['data']['stat'] ?? "",
              isReserved: item['data']?['isReserved'] == "true",
              callnumber: item['data']['callnumber'] ?? "",
              duedate: tryParseApiDate(item['data']['dueDate']),
            ),
          );
        }),
      );
    }
    if (response.data['serialCopies'] != null) {
      response.data['serialCopies'].forEach(
        (element) => element['children'].forEach((item) {
          result.add(
            Stock(
              branch: item['data']['branch_desc'] ?? "",
              subloca: item['data']['subloca_desc'] ?? "",
              category: item['data']['category_desc'] ?? "",
              collection: item['data']['collection_desc'] ?? "",
              status: item['data']['stat_desc'] ?? "",
              stat: item['data']['stat'] ?? "",
              isReserved: item['data']?['isReserved'] == "true",
              callnumber: item['data']['callnumber'] ?? "",
              duedate: tryParseApiDate(item['data']['dueDate']),
            ),
          );
        }),
      );
    }
    return result;
  }
}
