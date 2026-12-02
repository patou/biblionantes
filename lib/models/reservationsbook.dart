import 'package:biblionantes/models/date_parsing.dart';
import 'package:biblionantes/models/int_parsing.dart';
import 'package:biblionantes/models/book.dart';
import 'package:meta/meta.dart';

enum ReservationsStatus { none, available, notAvailable, soonAvailable }

@immutable
class ReservationsBook extends Book {
  final String seqNo;
  final String account;
  final String login;
  final DateTime resvDate;
  final DateTime? expiryDate;
  final ReservationsStatus status;
  final String branchName;
  final String branchCode;
  final String omnidexId;
  final int rank;
  final String documentNumber;

  ReservationsBook({
    required this.seqNo,
    required String title,
    required this.resvDate,
    required this.account,
    required this.login,
    required this.rank,
    required this.status,
    required this.branchName,
    required this.branchCode,
    required this.omnidexId,
    required this.documentNumber,
    this.expiryDate,
    String? id,
    String? localNumber,
    String? creators,
    String? issueCaption,
    String? type,
    String? imageURL,
    String? ark,
  }) : super(
         id: id ?? toId(seqNo),
         title: title,
         creators: creators,
         issueCaption: issueCaption,
         localNumber: localNumber,
         ark: ark,
         type: type,
         imageURL: imageURL,
       );

  factory ReservationsBook.fromJson(
    Map<String, dynamic> json,
    String account,
    String login,
  ) {
    final data = (json['data'] as Map<String, dynamic>?) ?? json;
    final branch = data['branch'] as Map?;
    return ReservationsBook(
      seqNo: data['seqNo']?.toString() ?? '',
      documentNumber: data['document']?.toString() ?? '',
      title: data['title']?.toString() ?? '',
      resvDate: parseApiDate(data['resvDate']?.toString()),
      expiryDate: tryParseApiDate(data['expiryDate']?.toString()),
      rank: parseApiInt(data['rank']),
      branchName: branch?['desc']?.toString() ?? '',
      branchCode: branch?['branchCode']?.toString() ?? '',
      omnidexId: data['omnidexId']?.toString() ?? '',
      status: parseReservationsStatus(data['statusCode']?.toString() ?? ''),
      account: account,
      login: login,
    );
  }

  static ReservationsStatus parseReservationsStatus(String statusCode) {
    ReservationsStatus status = ReservationsStatus.none;
    switch (statusCode) {
      case "ReservationCard.RESV_NOT_AVAILABLE":
        status = ReservationsStatus.notAvailable;
        break;
      case "ReservationCard.RESV_SOON_AVAILABLE":
        status = ReservationsStatus.soonAvailable;
        break;
      case "ReservationCard.RESV_AVAILABLE":
        status = ReservationsStatus.available;
        break;
      default:
        status = ReservationsStatus.none;
    }
    return status;
  }

  @override
  ReservationsBook copyWith({
    String? id,
    String? seqNo,
    String? localNumber,
    String? documentNumber,
    String? title,
    String? branchName,
    String? branchCode,
    String? omnidexId,
    DateTime? resvDate,
    DateTime? expiryDate,
    ReservationsStatus? status,
    int? rank,
    String? account,
    String? login,
    String? type,
    String? imageURL,
    String? creators,
    String? issueCaption,
    String? ark,
    bool? available,
  }) {
    return ReservationsBook(
      id: id ?? this.id,
      seqNo: seqNo ?? this.seqNo,
      localNumber: localNumber ?? this.localNumber,
      documentNumber: documentNumber ?? this.documentNumber,
      title: title ?? this.title,
      resvDate: resvDate ?? this.resvDate,
      rank: rank ?? this.rank,
      branchName: branchName ?? this.branchName,
      branchCode: branchCode ?? this.branchCode,
      omnidexId: omnidexId ?? this.omnidexId,
      status: status ?? this.status,
      expiryDate: expiryDate ?? this.expiryDate,
      account: account ?? this.account,
      login: login ?? this.login,
      type: type ?? this.type,
      imageURL: imageURL ?? this.imageURL,
      creators: creators ?? this.creators,
      issueCaption: issueCaption ?? this.issueCaption,
      ark: ark ?? this.ark,
    );
  }

  ReservationsBook copyFromBook(Book book) {
    return copyWith(
      localNumber: book.localNumber,
      title: book.title,
      type: book.type,
      imageURL: book.imageURL,
      creators: book.creators,
    );
  }

  @override
  List<Object?> get props => [
    ...super.props,
    account,
    resvDate,
    expiryDate,
    rank,
    branchName,
    branchCode,
    omnidexId,
    status,
    login,
  ];
}

/// On ne connais pas l'ID du document dans la liste des prêts et reservation seulement le seqNo.
/// L'id est composé de p::usmarcdef_ suivit du seqNo sur 10 chiffres.
toId(String seqNo) {
  return 'p::usmarcdef_${seqNo.padLeft(10, '0')}';
}
