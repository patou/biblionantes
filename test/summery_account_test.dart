import 'package:biblionantes/models/summery_account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SummeryAccount.fromJson handles null fields safely', () {
    final account = SummeryAccount.fromJson({
      'subscriberId': null,
      'firstName': 'Jean',
      'lastName': 'Dupont',
      'loanCount': null,
      'resvCount': '2',
      'maxLoans': 10,
      'overdueLoans': null,
      'subscriptionDate': null,
      'sex': null,
      'telephone': null,
      'emailAddress': null,
      'address1': null,
      'address2': null,
      'postalCode': null,
      'expiryDate': null,
      'trapLevel': null,
    });

    expect(account.id, '');
    expect(account.firstName, 'Jean');
    expect(account.lastName, 'Dupont');
    expect(account.loanCount, 0);
    expect(account.resvCount, 2);
    expect(account.maxLoans, 10);
    expect(account.overdueLoans, 0);
    expect(account.subscriptionDate, isNull);
    expect(account.expiryDate, isNull);
    expect(account.hasTrapLevel, isFalse);
  });

  test('SummeryAccount.fromJson parses dd/MM/yyyy dates', () {
    final account = SummeryAccount.fromJson({
      'subscriberId': '123',
      'firstName': 'Jean',
      'lastName': 'Dupont',
      'loanCount': '1',
      'resvCount': '0',
      'maxLoans': '15',
      'overdueLoans': '0',
      'subscriptionDate': '01/09/2025',
      'expiryDate': '31/08/2026',
      'trapLevel': 'Error',
    });

    expect(account.subscriptionDate, DateTime(2025, 9, 1));
    expect(account.expiryDate, DateTime(2026, 8, 31));
    expect(account.hasTrapLevel, isTrue);
  });
}
