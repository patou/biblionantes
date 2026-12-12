import 'dart:async';

import 'package:biblionantes/models/reservationsbook.dart';
import 'package:biblionantes/repositories/account_repository.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

part 'reservations_event.dart';
part 'reservations_state.dart';

class ReservationsBloc extends Bloc<ReservationsEvent, ReservationsState> {
  ReservationsBloc({required this.accountRepository})
    : super(ReservationsInitial()) {
    on<LoadReservationsEvent>(onLoadReservationsEvent);
  }

  final LibraryCardRepository accountRepository;
  int _loadGeneration = 0;

  FutureOr<void> onLoadReservationsEvent(
    LoadReservationsEvent event,
    Emitter<ReservationsState> emit,
  ) async {
    final generation = ++_loadGeneration;
    try {
      emit(ReservationsInProgress());
      final result = await accountRepository.loadReservationsList();
      if (generation != _loadGeneration) return;
      emit(
        ReservationsList(result.items, failedCardNames: result.failedCardNames),
      );

      final enriched = await accountRepository.resolveReservableBook(
        result.items,
      );
      if (generation == _loadGeneration) {
        emit(
          ReservationsList(enriched, failedCardNames: result.failedCardNames),
        );
      }
    } catch (error, stackTrace) {
      if (generation != _loadGeneration) return;
      print(error);
      print(stackTrace);
      emit(ResrvationsError(error.toString()));
      await FirebaseCrashlytics.instance.recordError(
        error,
        stackTrace,
        reason: 'onLoadReservationsEvent',
      );
    }
  }
}
