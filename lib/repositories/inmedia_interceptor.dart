// Reproduit ce que fait le front web de https://catalogue-bibliotheque.nantes.fr
// (InMedia / Syracuse) : cookie de session + en-tete X-InMedia-Authorization signe.
import 'dart:convert';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';

const catalogueHost = 'https://catalogue-bibliotheque.nantes.fr';

/// Hash maison du front (module "874113" de app.*.js) : pas cryptographique.
String inmediaHash(String s) {
  var n = 305419896;
  final units = s.codeUnits; // equivalent de charCodeAt (UTF-16)
  for (var i = 0; i < units.length; i++) {
    n += units[i] * (i + 1);
  }
  return n.toString();
}

class InMediaInterceptor extends Interceptor {
  InMediaInterceptor(this._dio);
  final Dio _dio;
  String? _ckSite; // lu dans settings.js
  String? _micrositeId;
  Future<void>? _init;

  /// Un GET sur settings.js ouvre la session (cookie) et donne ckSite.
  Future<void> _ensureSession() => _init ??= _load().catchError((e) {
    _init = null;
    throw e;
  });

  Future<void> _load() async {
    final r = await _dio.get<String>(
      '/in/rest/api/settings.js',
    ); // Dio "bootstrap", meme jar
    final txt = r.data ?? '';
    _ckSite = RegExp(r'"ckSite"\s*:\s*"([^"]+)"').firstMatch(txt)?.group(1);
    _micrositeId = RegExp(r'"mainsite"\s*:\s*"([^"]+)"')
        .firstMatch(txt)
        ?.group(1);
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      await _ensureSession();
    } catch (e) {
      return handler.reject(DioException(requestOptions: options, error: e));
    }
    String toSign;
    if (options.method == 'GET') {
      // "?" + parametres bruts (non encodes, sans le "_" anti-cache)
      final params = options.queryParameters.entries
          .where((e) => e.key != '_')
          .map((e) => '${e.key}=${e.value}')
          .join('&');
      toSign = '?$params';
    } else if (options.data is Map &&
        (options.contentType?.startsWith(Headers.formUrlEncodedContentType) ??
            false)) {
      final body = Transformer.urlEncodeMap(
        Map<String, dynamic>.from(options.data as Map),
        options.listFormat,
      );
      options.data = body;
      toSign = body;
    } else if (options.data is Map || options.data is List) {
      final body = jsonEncode(options.data);
      options.data = body; // on envoie exactement la chaine signee
      options.contentType = Headers.jsonContentType;
      toSign = body;
    } else {
      toSign = options.data?.toString() ?? '';
    }
    // Compte connecte : l'ancien code mettait 'Authorization: Bearer <token>'.
    // Le front envoie "Bearer <token|null> <ckSite> <hash>".
    // Les repositories passent encore 'Authorization: Bearer <token>' ou
    // 'X-InMedia-Authorization: Bearer <token> 3' : on recupere le token.
    String token = 'null';
    final auth =
        options.headers.remove('Authorization') ??
        options.headers['X-InMedia-Authorization'];
    if (auth is String) {
      final parts = auth.split(' ');
      if (parts.length > 1 && parts[1].isNotEmpty) token = parts[1];
    }
    options.headers['X-InMedia-Authorization'] =
        'Bearer $token $_ckSite ${inmediaHash(toSign)}';
    if (_micrositeId != null) options.headers['X-microsite-id'] = _micrositeId;
    handler.next(options);
  }
}

/// [adapter] sert aux tests d'integration (fausses reponses, sans reseau).
Dio createCatalogueDio({HttpClientAdapter? adapter}) {
  final jar = CookieJar();
  final dio = Dio(
    BaseOptions(
      baseUrl: '$catalogueHost/in/rest/api/',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  // L'appel settings.js de l'intercepteur doit partager le jar : on lui passe un Dio
  // qui utilise le meme CookieManager.
  final bootstrap = Dio(BaseOptions(baseUrl: catalogueHost))
    ..interceptors.add(CookieManager(jar));
  if (adapter != null) {
    dio.httpClientAdapter = adapter;
  }
  // The bootstrap and API belong to the same client lifecycle.
  bootstrap.httpClientAdapter = dio.httpClientAdapter;
  // InMediaInterceptor doit s'executer avant CookieManager pour initialiser
  // la session (settings.js -> JSESSIONID) avant la lecture du cookie.
  dio.interceptors.add(InMediaInterceptor(bootstrap));
  dio.interceptors.add(CookieManager(jar));
  return dio;
}
