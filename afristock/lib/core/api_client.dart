import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config.dart';
import 'langue.dart';
import 'token_storage.dart';

/// Erreur renvoyée par l'API, déjà traduite en message affichable.
class ApiException implements Exception {
  ApiException(this.message, {this.status, this.code, this.fieldErrors = const {}});

  final String message;
  final int? status;

  /// Code métier de l'API (`identifiants_invalides`, `compte_inactif`, `limite_plan`...).
  final String? code;

  /// Erreurs de validation par champ (HTTP 422).
  final Map<String, String> fieldErrors;

  /// Le jeton n'est plus valable ou le compte n'a plus accès : il faut se reconnecter.
  bool get sessionInvalide => status == 401 || code == 'compte_inactif';

  factory ApiException.fromDio(DioException e) {
    final data = e.response?.data;
    if (e.response == null) {
      return ApiException(
        Langue.textes.erreurReseau,
      );
    }

    final champs = <String, String>{};
    if (data is Map && data['errors'] is Map) {
      (data['errors'] as Map).forEach((cle, valeur) {
        if (valeur is List && valeur.isNotEmpty) champs['$cle'] = '${valeur.first}';
      });
    }

    final message = data is Map && data['message'] is String
        ? data['message'] as String
        : Langue.textes.erreurServeurCode('${e.response?.statusCode}');

    return ApiException(
      message,
      status: e.response?.statusCode,
      code: data is Map ? data['code'] as String? : null,
      fieldErrors: champs,
    );
  }

  @override
  String toString() => message;
}

/// Exécute un appel Dio et traduit les erreurs réseau/HTTP en [ApiException].
Future<T> appelApi<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on DioException catch (e) {
    throw ApiException.fromDio(e);
  }
}

/// Incrémenté quand l'API refuse la session en cours (jeton révoqué, compte désactivé,
/// abonnement expiré) : le contrôleur d'authentification renvoie alors à la connexion.
final sessionRefuseeProvider = StateProvider<int>((ref) => 0);

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: apiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 20),
    headers: {'Accept': 'application/json'},
  ));

  dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
    // Les messages d'erreur, factures et rapports du serveur suivent la langue de l'application.
    options.headers['Accept-Language'] = Langue.courante.languageCode;
    final token = await ref.read(tokenStorageProvider).read();
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }, onError: (erreur, handler) {
    final reponse = erreur.response;
    final aEnvoyeUnJeton = erreur.requestOptions.headers.containsKey('Authorization');
    final donnees = reponse?.data;
    final refusee = reponse?.statusCode == 401 ||
        (donnees is Map && donnees['code'] == 'compte_inactif');
    if (aEnvoyeUnJeton && refusee) ref.read(sessionRefuseeProvider.notifier).state++;
    handler.next(erreur);
  }));

  return dio;
});
