import 'package:biblionantes/models/reservation.dart';
import 'package:biblionantes/models/summery_account.dart';
import 'package:biblionantes/repositories/account_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ReserveBookDialog extends StatefulWidget {
  final String bookId;

  const ReserveBookDialog({super.key, required this.bookId});

  @override
  ReserveBookDialogState createState() => ReserveBookDialogState();
}

class ReserveBookDialogState extends State<ReserveBookDialog> {
  String? _account;
  String? _lieu;
  final _formKey = GlobalKey<FormState>();
  bool _loadingChoices = false;
  bool _choicesFailed = false;
  bool _submitting = false;
  int _choicesRequest = 0;
  List<ReservationChoices> _reservationChoices = [];

  @override
  void initState() {
    super.initState();
    final accounts = context.read<LibraryCardRepository>().accounts;
    if (accounts.isNotEmpty) _loadReservationChoices(accounts.first);
  }

  Future<void> _loadReservationChoices(LibraryCard card) async {
    final request = ++_choicesRequest;
    setState(() {
      _account = card.login;
      _lieu = null;
      _reservationChoices = [];
      _loadingChoices = true;
      _choicesFailed = false;
    });
    try {
      final choices = await context
          .read<LibraryCardRepository>()
          .reservationChoices(widget.bookId, card)
          .timeout(const Duration(seconds: 25));
      if (!mounted || request != _choicesRequest) return;
      setState(() {
        _reservationChoices = choices;
        _loadingChoices = false;
      });
    } catch (_) {
      if (!mounted || request != _choicesRequest) return;
      setState(() {
        _choicesFailed = true;
        _loadingChoices = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    var libraryCardRepository = context.read<LibraryCardRepository>();
    var accounts = libraryCardRepository.accounts;
    if (accounts.isEmpty) {
      return AlertDialog(
        title: const Row(children: [Text("Pas de carte")]),
        content: const Text(
          "Vous devez ajouter une carte pour pouvoir effectuer une réservation",
        ),
        actions: <Widget>[
          TextButton(
            child: const Text('Fermer'),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
        ],
      );
    }
    final canChooseLocation = !_submitting && _reservationChoices.isNotEmpty;
    return AlertDialog(
      title: const Text("Réserver ce document"),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Avec quelle carte ?",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            DropdownButtonFormField<String>(
              focusColor: Colors.white,
              isExpanded: true,
              initialValue: _account,
              iconEnabledColor: Colors.black,
              items: accounts.map<DropdownMenuItem<String>>((
                LibraryCard value,
              ) {
                return DropdownMenuItem<String>(
                  value: value.login,
                  child: Text(value.name, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              hint: const Text(
                "Choisissez une carte",
                overflow: TextOverflow.ellipsis,
              ),
              onChanged: _submitting
                  ? null
                  : (value) {
                      if (value == null || value == _account) return;
                      _loadReservationChoices(
                        accounts.firstWhere((card) => card.login == value),
                      );
                    },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Choisissez une carte';
                }
                return null;
              },
            ),
            const Text(
              "Lieu de retrait",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            DropdownButtonFormField<String>(
              focusColor: Colors.white,
              key: ValueKey(_choicesRequest),
              isExpanded: true,
              initialValue: _lieu,
              iconEnabledColor: Colors.black,
              items: _reservationChoices.map<DropdownMenuItem<String>>((
                ReservationChoices value,
              ) {
                return DropdownMenuItem<String>(
                  value: value.code,
                  child: Text(value.name, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              hint: const Text(
                "Choisissez le lieu de retrait",
                overflow: TextOverflow.ellipsis,
              ),
              onChanged: canChooseLocation
                  ? (value) => setState(() => _lieu = value)
                  : null,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Choisissez un lieu de retrait';
                }
                return null;
              },
            ),
            if (_loadingChoices)
              const Text('Chargement des lieux de retrait…')
            else if (_choicesFailed)
              Semantics(
                liveRegion: true,
                child: const Text(
                  'Impossible de charger les lieux de retrait pour cette carte.',
                ),
              )
            else if (_reservationChoices.isEmpty)
              const Text('Aucun lieu de retrait proposé pour cette carte.'),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          style: ButtonStyle(
            foregroundColor: WidgetStateProperty.all(Colors.black45),
          ),
          child: const Text('Annuler'),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        if (_loadingChoices || _submitting)
          const SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else if (_choicesFailed)
          TextButton(
            onPressed: () => _loadReservationChoices(
              accounts.firstWhere((card) => card.login == _account),
            ),
            child: const Text('Réessayer'),
          )
        else
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: canChooseLocation
                ? () async {
                    if (_formKey.currentState!.validate()) {
                      await doReserveBook(context);
                    }
                  }
                : null,
            child: const Text('Réserver'),
          ),
      ],
    );
  }

  Future<void> doReserveBook(BuildContext context) async {
    try {
      setState(() {
        _submitting = true;
      });
      bool reserved = await context.read<LibraryCardRepository>().reserveBook(
        _account!,
        _lieu!,
        widget.bookId,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: reserved ? Colors.lightGreen : Colors.redAccent,
          content: Text(
            reserved
                ? "Document reservé, vous recevrez un mail lors qu'il sera disponible."
                : "Il n'est pas possible de réserver ce document",
          ),
        ),
      );
      Navigator.of(context).pop(reserved);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text(
            """Il n'est pas possible de réserver ce document : $error""",
          ),
        ),
      );
      Navigator.of(context).pop(false);
    }
  }
}
