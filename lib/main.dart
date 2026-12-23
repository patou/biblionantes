import 'package:biblionantes/bloc/library_card/library_card_bloc.dart';
import 'package:biblionantes/diagnostics.dart';
import 'package:biblionantes/network/dio_sessions.dart';
import 'package:biblionantes/repositories/account_repository.dart';
import 'package:biblionantes/repositories/search.dart';
import 'package:biblionantes/router.dart';
import 'package:dio/dio.dart';
import 'package:biblionantes/repositories/inmedia_interceptor.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Pass all uncaught errors from the framework to Crashlytics.
  FlutterError.onError = (details) => FirebaseCrashlytics.instance
      .recordFlutterFatalError(safeFlutterErrorDetails(details));

  runApp(BiblioNantesApp());
}

/// Theme Material 2 (barre bleue, champs soulignes) comme sur les captures du
/// README : Flutter 3.x active Material 3 par defaut, ce qui change tout le style.
ThemeData appTheme() => ThemeData(
  useMaterial3: false,
  primarySwatch: Colors.blue,
  visualDensity: VisualDensity.adaptivePlatformDensity,
);

class BiblioNantesApp extends StatelessWidget {
  final _appRouter = AppRouter();

  final Dio Function() _createClient;

  BiblioNantesApp({super.key, Dio Function()? createClient})
    : _createClient = createClient ?? createCatalogueDio;

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(
          create: (_) => DioSessions(_createClient),
          dispose: (sessions) => sessions.dispose(),
        ),
        RepositoryProvider(
          create: (context) =>
              LibraryCardRepository.withSessions(context.read()),
          dispose: (repository) => repository.dispose(),
        ),
        RepositoryProvider(
          create: (context) => SearchRepository(
            client: context.read<DioSessions>().publicClient,
          ),
        ),
      ],
      child: BlocProvider(
        create: (context) =>
            LibraryCardBloc(accountRepository: context.read())
              ..add(LoadLibraryCardEvent()),
        lazy: false,
        child: MaterialApp.router(
          title: 'Biblio Nantes',
          theme: appTheme(),
          routerConfig: _appRouter.config(),
        ),
      ),
    );
  }
}
