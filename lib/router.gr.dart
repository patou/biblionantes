// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

part of 'router.dart';

/// generated route for
/// [AboutPage]
class AboutRoute extends PageRouteInfo<void> {
  const AboutRoute({List<PageRouteInfo>? children})
    : super(AboutRoute.name, initialChildren: children);

  static const String name = 'AboutRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const AboutPage();
    },
  );
}

/// generated route for
/// [AccountPage]
class AccountRoute extends PageRouteInfo<AccountRouteArgs> {
  AccountRoute({Key? key, List<PageRouteInfo>? children})
    : super(
        AccountRoute.name,
        args: AccountRouteArgs(key: key),
        initialChildren: children,
      );

  static const String name = 'AccountRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<AccountRouteArgs>(
        orElse: () => const AccountRouteArgs(),
      );
      return AccountPage(key: args.key);
    },
  );
}

class AccountRouteArgs {
  const AccountRouteArgs({this.key});

  final Key? key;

  @override
  String toString() {
    return 'AccountRouteArgs{key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AccountRouteArgs) return false;
    return key == other.key;
  }

  @override
  int get hashCode => key.hashCode;
}

/// generated route for
/// [AccountTabPage]
class AccountTab extends PageRouteInfo<void> {
  const AccountTab({List<PageRouteInfo>? children})
    : super(AccountTab.name, initialChildren: children);

  static const String name = 'AccountTab';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const AccountTabPage();
    },
  );
}

/// generated route for
/// [AppPage]
class AppRoute extends PageRouteInfo<void> {
  const AppRoute({List<PageRouteInfo>? children})
    : super(AppRoute.name, initialChildren: children);

  static const String name = 'AppRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const AppPage();
    },
  );
}

/// generated route for
/// [DetailPage]
class DetailRoute extends PageRouteInfo<DetailRouteArgs> {
  DetailRoute({
    required String id,
    String? action,
    String? account,
    String? documentNumber,
    String? seqNo,
    String? branchCode,
    String? omnidexId,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
         DetailRoute.name,
         args: DetailRouteArgs(
           id: id,
           action: action,
           account: account,
           documentNumber: documentNumber,
           seqNo: seqNo,
           branchCode: branchCode,
           omnidexId: omnidexId,
           key: key,
         ),
         rawPathParams: {'id': id},
         rawQueryParams: {
           'action': action,
           'account': account,
           'documentNumber': documentNumber,
           'seqNo': seqNo,
           'branchCode': branchCode,
           'omnidexId': omnidexId,
         },
         initialChildren: children,
       );

  static const String name = 'DetailRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final queryParams = data.queryParams;
      final args = data.argsAs<DetailRouteArgs>(
        orElse: () => DetailRouteArgs(
          id: pathParams.getString('id'),
          action: queryParams.optString('action'),
          account: queryParams.optString('account'),
          documentNumber: queryParams.optString('documentNumber'),
          seqNo: queryParams.optString('seqNo'),
          branchCode: queryParams.optString('branchCode'),
          omnidexId: queryParams.optString('omnidexId'),
        ),
      );
      return DetailPage(
        id: args.id,
        action: args.action,
        account: args.account,
        documentNumber: args.documentNumber,
        seqNo: args.seqNo,
        branchCode: args.branchCode,
        omnidexId: args.omnidexId,
        key: args.key,
      );
    },
  );
}

class DetailRouteArgs {
  const DetailRouteArgs({
    required this.id,
    this.action,
    this.account,
    this.documentNumber,
    this.seqNo,
    this.branchCode,
    this.omnidexId,
    this.key,
  });

  final String id;

  final String? action;

  final String? account;

  final String? documentNumber;

  final String? seqNo;

  final String? branchCode;

  final String? omnidexId;

  final Key? key;

  @override
  String toString() {
    return 'DetailRouteArgs{id: $id, action: $action, account: $account, documentNumber: $documentNumber, seqNo: $seqNo, branchCode: $branchCode, omnidexId: $omnidexId, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DetailRouteArgs) return false;
    return id == other.id &&
        action == other.action &&
        account == other.account &&
        documentNumber == other.documentNumber &&
        seqNo == other.seqNo &&
        branchCode == other.branchCode &&
        omnidexId == other.omnidexId &&
        key == other.key;
  }

  @override
  int get hashCode =>
      id.hashCode ^
      action.hashCode ^
      account.hashCode ^
      documentNumber.hashCode ^
      seqNo.hashCode ^
      branchCode.hashCode ^
      omnidexId.hashCode ^
      key.hashCode;
}

/// generated route for
/// [LoansPage]
class LoansRoute extends PageRouteInfo<void> {
  const LoansRoute({List<PageRouteInfo>? children})
    : super(LoansRoute.name, initialChildren: children);

  static const String name = 'LoansRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const LoansPage();
    },
  );
}

/// generated route for
/// [LoansTabPage]
class LoansTab extends PageRouteInfo<void> {
  const LoansTab({List<PageRouteInfo>? children})
    : super(LoansTab.name, initialChildren: children);

  static const String name = 'LoansTab';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const LoansTabPage();
    },
  );
}

/// generated route for
/// [ReservationPage]
class ReservationRoute extends PageRouteInfo<void> {
  const ReservationRoute({List<PageRouteInfo>? children})
    : super(ReservationRoute.name, initialChildren: children);

  static const String name = 'ReservationRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const ReservationPage();
    },
  );
}

/// generated route for
/// [ReservationTabPage]
class ReservationTab extends PageRouteInfo<void> {
  const ReservationTab({List<PageRouteInfo>? children})
    : super(ReservationTab.name, initialChildren: children);

  static const String name = 'ReservationTab';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const ReservationTabPage();
    },
  );
}

/// generated route for
/// [SearchListPage]
class SearchListRoute extends PageRouteInfo<void> {
  const SearchListRoute({List<PageRouteInfo>? children})
    : super(SearchListRoute.name, initialChildren: children);

  static const String name = 'SearchListRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const SearchListPage();
    },
  );
}

/// generated route for
/// [SearchPage]
class SearchRoute extends PageRouteInfo<void> {
  const SearchRoute({List<PageRouteInfo>? children})
    : super(SearchRoute.name, initialChildren: children);

  static const String name = 'SearchRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const SearchPage();
    },
  );
}

/// generated route for
/// [SearchTabPage]
class SearchTab extends PageRouteInfo<void> {
  const SearchTab({List<PageRouteInfo>? children})
    : super(SearchTab.name, initialChildren: children);

  static const String name = 'SearchTab';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const SearchTabPage();
    },
  );
}

/// generated route for
/// [WebPage]
class WebRoute extends PageRouteInfo<void> {
  const WebRoute({List<PageRouteInfo>? children})
    : super(WebRoute.name, initialChildren: children);

  static const String name = 'WebRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const WebPage();
    },
  );
}
