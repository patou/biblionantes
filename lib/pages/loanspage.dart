// ignore_for_file: unnecessary_const

import 'package:auto_route/auto_route.dart';
import 'package:biblionantes/bloc/loans/loans_bloc.dart';
import 'package:biblionantes/models/loansbook.dart';
import 'package:biblionantes/widgets/book_card.dart';
import 'package:biblionantes/widgets/card_load_warning.dart';
import 'package:biblionantes/widgets/no_result_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:grouped_list/grouped_list.dart';
import 'package:intl/intl.dart';

import '../router.dart';

final DateFormat dateFormat = DateFormat("dd/MM/yyyy");

@RoutePage()
class LoansPage extends StatelessWidget {
  const LoansPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          LoansBloc(accountRepository: context.read())..add(LoadLoansEvent()),
      child: BlocBuilder<LoansBloc, LoansState>(
        builder: (context, state) {
          final event = context.read<LoansBloc>();
          return Scaffold(
            appBar: buildAppBar(state, event),
            floatingActionButton: buildFloatingActionButton(state, event),
            body: buildBody(state, event, context),
          );
        },
      ),
    );
  }

  AppBar buildAppBar(LoansState state, LoansBloc event) {
    if (state is LoansList && state.list.isNotEmpty) {
      return AppBar(
        title: const Text('Mes livres empruntés'),
        centerTitle: true,
        actions: [
          PopupMenuButton<LoansBookGroupBy>(
            onSelected: (groupBy) {
              event.add(ChangeGroupByLoansEvent(groupBy: groupBy));
            },
            icon: const Icon(Icons.sort),
            itemBuilder: (BuildContext context) {
              return <PopupMenuEntry<LoansBookGroupBy>>[
                const PopupMenuItem(
                  child: const Text('Grouper les documents par :'),
                ),
                PopupMenuItem<LoansBookGroupBy>(
                  value: LoansBookGroupBy.account,
                  child: ListTile(
                    leading: const Icon(Icons.card_membership),
                    title: const Text('Carte de bibliothèque'),
                    trailing: state.groupBy == LoansBookGroupBy.account
                        ? const Icon(Icons.check_circle)
                        : const Icon(Icons.circle_outlined),
                  ),
                ),
                PopupMenuItem<LoansBookGroupBy>(
                  value: LoansBookGroupBy.returnDate,
                  child: ListTile(
                    leading: const Icon(Icons.date_range),
                    title: const Text('Date de retour'),
                    trailing: state.groupBy == LoansBookGroupBy.returnDate
                        ? const Icon(Icons.check_circle)
                        : const Icon(Icons.circle_outlined),
                  ),
                ),
              ];
            },
          ),
        ],
      );
    }
    return AppBar(title: const Text('Mes livres empruntés'), centerTitle: true);
  }

  Widget buildBody(LoansState state, LoansBloc event, BuildContext context) {
    if (state is LoansInProgress) {
      return const Center(child: CircularProgressIndicator());
    } else if (state is LoansList) {
      List<LoansBook> list = state.list;
      if (list.isEmpty) {
        if (state.failedCardNames.isNotEmpty) {
          return CardLoadWarning(
            cardNames: state.failedCardNames,
            onRetry: () => event.add(LoadLoansEvent()),
            child: const Center(child: Text('Aucun emprunt à afficher')),
          );
        }
        return NoResultWidget(
          noResultText: 'Aucun emprunt en cours',
          retryButtonText: 'Rafraichir',
          onRetry: () async {
            event.add(LoadLoansEvent());
          },
        );
      }
      final results = RefreshIndicator(
        onRefresh: () async {
          event.add(LoadLoansEvent());
        },
        child: GroupedListView<LoansBook, String>(
          elements: list,
          groupBy: groupBy(state.groupBy),
          useStickyGroupSeparators: true,
          physics: const AlwaysScrollableScrollPhysics(),
          groupSeparatorBuilder: (String value) =>
              buildGroupSeparator(value, state.groupBy),
          itemBuilder: (c, element) {
            return GestureDetector(
              onLongPress: () {
                event.add(SelectLoansEvent(documentId: element.documentNumber));
              },
              onTap: () {
                if (state.isSelectionMode) {
                  event.add(
                    SelectLoansEvent(documentId: element.documentNumber),
                  );
                } else {
                  context.pushRoute(
                    DetailRoute(
                      id: element.id,
                      action: element.renewable ? 'renew' : null,
                      account: element.renewable ? element.login : null,
                      documentNumber: element.documentNumber,
                    ),
                  );
                }
              },
              child: BookCard(
                book: element,
                widget: LoansReturn(loansBook: element),
                isSelected: state.isSelected(element.documentNumber),
                isSelectedMode: state.isSelectionMode,
              ),
            );
          },
        ),
      );
      return CardLoadWarning(
        cardNames: state.failedCardNames,
        onRetry: () => event.add(LoadLoansEvent()),
        child: results,
      );
    } else {
      return NoResultWidget(
        noResultText: 'Une erreur est apparue',
        retryButtonText: 'Ré-essayer',
        onRetry: () async {
          event.add(LoadLoansEvent());
        },
      );
    }
  }

  Padding buildGroupSeparator(String value, LoansBookGroupBy groupBy) {
    var title = value;
    var color = Colors.blue;
    if (groupBy == LoansBookGroupBy.returnDate) {
      var date = DateTime.parse(value);
      title = dateFormat.format(date);
      var dateDifferenceDays = date.difference(DateTime.now()).inDays;
      title += formatDaysLeft(dateDifferenceDays);
      if (dateDifferenceDays <= 0) {
        color = Colors.red;
      } else if (dateDifferenceDays <= 4) {
        color = Colors.orange;
      }
    }
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  String Function(LoansBook) groupBy(LoansBookGroupBy groupByElement) {
    return (element) {
      switch (groupByElement) {
        case LoansBookGroupBy.returnDate:
          return element.returnDate.toString();
        case LoansBookGroupBy.account:
          return element.account;
      }
    };
  }

  FloatingActionButton? buildFloatingActionButton(
    LoansState state,
    LoansBloc event,
  ) {
    if (state is LoansList && state.list.isNotEmpty) {
      if (state.isSelectionMode) {
        return FloatingActionButton(
          onPressed: () => event.add(QuitSelectionModeLoansEvent()),
          child: Text(
            state.selectedFlag.values
                .where((element) => element)
                .length
                .toString(),
          ),
        );
      } else {
        return FloatingActionButton(
          onPressed: () => event.add(EnterSelectionModeLoansEvent()),
          child: const Icon(Icons.library_add_check_outlined),
        );
      }
    }
    return null;
  }
}

class LoansReturn extends StatelessWidget {
  const LoansReturn({super.key, required this.loansBook});

  final LoansBook loansBook;

  @override
  Widget build(BuildContext context) {
    var color = Colors.black;
    var dateDifferenceDays = loansBook.returnDate
        .difference(DateTime.now())
        .inDays;
    if (dateDifferenceDays <= 0) {
      color = Colors.redAccent;
    } else if (dateDifferenceDays <= 5) {
      color = Colors.orangeAccent;
    }
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 1.0,
        vertical: 0.0,
      ),
      visualDensity: const VisualDensity(horizontal: 0, vertical: -4.0),
      minVerticalPadding: 0,
      horizontalTitleGap: 0,
      textColor: color,
      leading: Icon(Icons.date_range, color: color),
      title: Text(
        dateFormat.format(loansBook.returnDate) +
            formatDaysLeft(dateDifferenceDays),
      ),
      subtitle: const Text("Date de retour"),
    );
  }
}

String formatDaysLeft(int dateDifferenceDays) {
  if (dateDifferenceDays <= 0) {
    return ' (retard de ${-dateDifferenceDays} jours)';
  }
  if (dateDifferenceDays <= 5) {
    return ' (dans $dateDifferenceDays jours)';
  }
  return '';
}
