import 'package:biblionantes/models/date_parsing.dart';
import 'package:biblionantes/models/int_parsing.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

@immutable
class SummeryAccount {
  final String id;
  final String firstName;
  final String lastName;
  final int loanCount;
  final int resvCount;
  final int overdueLoans;
  final int maxLoans;
  final DateTime? subscriptionDate;
  final String sex;
  final String telephone;
  final String emailAddress;
  final String street;
  final String city;
  final String postalCode;
  final DateTime? expiryDate;
  final bool hasTrapLevel;

  const SummeryAccount({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.loanCount,
    required this.maxLoans,
    required this.resvCount,
    required this.overdueLoans,
    this.subscriptionDate,
    required this.sex,
    required this.telephone,
    required this.emailAddress,
    required this.street,
    required this.city,
    required this.postalCode,
    this.expiryDate,
    required this.hasTrapLevel,
  });

  factory SummeryAccount.fromJson(Map<String, dynamic> json) {
    return SummeryAccount(
      id: json['subscriberId']?.toString() ?? '',
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      loanCount: parseApiInt(json['loanCount']),
      resvCount: parseApiInt(json['resvCount']),
      maxLoans: parseApiInt(json['maxLoans']),
      overdueLoans: parseApiInt(json['overdueLoans']),
      subscriptionDate: tryParseApiDate(json['subscriptionDate']?.toString()),
      sex: json['sex']?.toString() ?? '',
      telephone: json['telephone']?.toString() ?? '',
      emailAddress: json['emailAddress']?.toString() ?? '',
      street: json['address1']?.toString() ?? '',
      city: json['address2']?.toString() ?? '',
      postalCode: json['postalCode']?.toString() ?? '',
      expiryDate: tryParseApiDate(json['expiryDate']?.toString()),
      hasTrapLevel: json['trapLevel'] == 'Error',
    );
  }
}

@immutable
class AuthentInfo {
  final String token;
  final String login;
  final String userId;

  const AuthentInfo({
    required this.token,
    required this.login,
    required this.userId,
  });

  factory AuthentInfo.fromJson(Map<String, dynamic> json) {
    return AuthentInfo(
      login: json['login']?.toString() ?? '',
      token: json['token']?.toString() ?? '',
      userId: json['userid']?.toString() ?? '',
    );
  }
}

class LibraryCard extends Equatable {
  static const String separator = "\x00";
  final String login;
  final String password;
  final String userId;
  final String name;

  const LibraryCard({
    required this.login,
    required this.password,
    required this.userId,
    required this.name,
  });

  factory LibraryCard.fromSharedPref(String str) {
    var parts = str.split(separator);
    return LibraryCard(
      login: parts[0],
      password: parts[1],
      userId: parts[2],
      name: parts[3],
    );
  }

  String toSharedPref() {
    return [login, password, userId, name].join(separator);
  }

  @override
  List<Object?> get props => [login, password, userId, name];
}
