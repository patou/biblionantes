import 'dart:async';

import 'package:biblionantes/diagnostics.dart';
import 'package:biblionantes/models/loansbook.dart';
import 'package:biblionantes/repositories/account_repository.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

part 'loans_event.dart';
part 'loans_state.dart';

class LoansBloc extends Bloc<LoansEvent, LoansState> {
  LoansBloc({required this.accountRepository}) : super(LoansInitial()) {
    on<LoadLoansEvent>(onLoadLoansEvent);
    on<SelectLoansEvent>(onSelectLoandEvent);
    on<EnterSelectionModeLoansEvent>(onEnterSelectionModeLoansEvent);
    on<QuitSelectionModeLoansEvent>(onQuitSelectionModeLoansEvent);
    on<ChangeGroupByLoansEvent>(onChangeGroupByLoansEvent);
  }

  final LibraryCardRepository accountRepository;
  int _loadGeneration = 0;

  FutureOr<void> onSelectLoandEvent(
    SelectLoansEvent event,
    Emitter<LoansState> emit,
  ) {
    var currentState = state;
    if (currentState is LoansList) {
      emit(currentState.selectDocument(event.documentId));
    }
  }

  FutureOr<void> onEnterSelectionModeLoansEvent(
    EnterSelectionModeLoansEvent event,
    Emitter<LoansState> emit,
  ) {
    var currentState = state;
    if (currentState is LoansList) {
      emit(currentState.copyWith(isSelectionMode: true));
    }
  }

  FutureOr<void> onQuitSelectionModeLoansEvent(
    QuitSelectionModeLoansEvent event,
    Emitter<LoansState> emit,
  ) {
    var currentState = state;
    if (currentState is LoansList) {
      emit(currentState.copyWith(isSelectionMode: false, selectedFlag: {}));
    }
  }

  FutureOr<void> onLoadLoansEvent(
    LoadLoansEvent event,
    Emitter<LoansState> emit,
  ) async {
    final generation = ++_loadGeneration;
    try {
      emit(LoansInProgress());
      final result = await accountRepository.loadLoansList();
      if (generation != _loadGeneration) return;
      emit(
        LoansList(list: result.items, failedCardNames: result.failedCardNames),
      );

      final enriched = await accountRepository.resolveBook(result.items);
      final current = state;
      if (generation == _loadGeneration && current is LoansList) {
        emit(current.copyWith(list: enriched));
      }
    } catch (error, stackTrace) {
      if (generation != _loadGeneration) return;
      final diagnostic = safeDiagnosticMessage(error);
      emit(LoansError(diagnostic));
      await FirebaseCrashlytics.instance.recordError(
        diagnostic,
        stackTrace,
        reason: 'onLoadLoansEvent',
      );
    }
  }

  FutureOr<void> onChangeGroupByLoansEvent(
    ChangeGroupByLoansEvent event,
    Emitter<LoansState> emit,
  ) {
    var currentState = state;
    if (currentState is LoansList) {
      emit(currentState.copyWith(groupBy: event.groupBy));
    }
  }
}
