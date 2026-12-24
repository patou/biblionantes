import 'package:biblionantes/models/summery_account.dart';
import 'package:dio/dio.dart';

const cardNumberExtra = 'cardNumber';
const _authenticationRequest = '_authenticationRequest';
const _retriedRequest = '_authenticationRetried';

/// Authenticates requests on the Dio client belonging to one card's session.
class AuthenticationInterceptor extends Interceptor {
  AuthenticationInterceptor(this._dio, this.cardNumber);

  final Dio _dio;
  final String cardNumber;
  String? _password;
  AuthentInfo? _auth;
  Future<AuthentInfo>? _refresh;
  String? _refreshPassword;
  final _requestAuth = Expando<AuthentInfo>();

  void setPassword(String password) {
    if (_password != password) {
      _password = password;
      _auth = null;
    }
  }

  Future<AuthentInfo> authenticate() async {
    while (true) {
      final cached = _auth;
      if (cached != null) return cached;
      if (_refresh == null) {
        _refreshPassword = _password;
        _refresh = _authenticate().whenComplete(() {
          _refresh = null;
          _refreshPassword = null;
        });
      }
      final password = _refreshPassword;
      try {
        final auth = await _refresh!;
        if (_password == password) return auth;
      } catch (_) {
        if (_password == password) rethrow;
      }
    }
  }

  Future<AuthentInfo> _authenticate() async {
    final password = _password;
    if (password == null) {
      throw StateError('No credentials available for card');
    }
    final response = await _dio.post<dynamic>(
      'authenticate',
      data: {
        'username': cardNumber,
        'password': password,
        'birthdate': '',
        'locale': 'fr',
      },
      options: Options(
        extra: {cardNumberExtra: cardNumber, _authenticationRequest: true},
      ),
    );
    final data = response.data;
    if (response.statusCode != 200 ||
        data is! Map<String, dynamic> ||
        data['errorResponse'] == true) {
      throw const FormatException('Invalid authentication response');
    }
    final auth = AuthentInfo.fromJson(data);
    if (auth.token.isEmpty) {
      throw const FormatException('Authentication response has no token');
    }
    if (_password == password) _auth = auth;
    return auth;
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[_authenticationRequest] == true) {
      handler.next(options);
      return;
    }
    if (options.extra[cardNumberExtra] != cardNumber) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: StateError('Request does not match the card session'),
        ),
      );
      return;
    }
    try {
      final auth = await authenticate();
      _requestAuth[options] = auth;
      options.headers['Authorization'] = 'Bearer ${auth.token}';
      handler.next(options);
    } catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  bool _isExpired(Response<dynamic>? response) {
    final data = response?.data;
    return response?.statusCode == 401 ||
        (data is Map && data['code'] == 'INVALID_SESSION');
  }

  bool _canRetry(RequestOptions options) =>
      options.extra[_authenticationRequest] != true &&
      options.extra[_retriedRequest] != true &&
      options.data is! FormData &&
      options.data is! Stream;

  Future<Response<dynamic>> _retry(RequestOptions options) async {
    _invalidate(options);
    options.extra[_retriedRequest] = true;
    return _dio.fetch<dynamic>(options);
  }

  void _invalidate(RequestOptions options) {
    if (identical(_auth, _requestAuth[options])) _auth = null;
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) async {
    if (!_isExpired(response)) {
      handler.next(response);
      return;
    }
    if (!_canRetry(response.requestOptions)) {
      _invalidate(response.requestOptions);
      handler.next(response);
      return;
    }
    try {
      handler.resolve(await _retry(response.requestOptions));
    } on DioException catch (error) {
      handler.reject(error);
    }
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (!_isExpired(err.response)) {
      handler.next(err);
      return;
    }
    if (!_canRetry(err.requestOptions)) {
      _invalidate(err.requestOptions);
      handler.next(err);
      return;
    }
    try {
      handler.resolve(await _retry(err.requestOptions));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}
