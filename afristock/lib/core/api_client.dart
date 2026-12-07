import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config.dart';
import 'langue.dart';
import 'token_storage.dart';

/// Erreur renvoyée par l'API, déjà traduite en message affichable.
class ApiException implements Exception {
  ApiException(this.message, {this.status, this.code, this.fieldErrors = const {}, this.reseau = false, this.donnees});

  final String message;
  final int? status;

  /// Code métier de l'API (`identifiants_invalides`, `compte_inactif`, `limite_plan`...).
  final String? code;

  /// Erreurs de validation par champ (HTTP 422).
  final Map<String, String> fieldErrors;

  /// Aucune réponse du serveur (pas de connexion, serveur éteint, délai dépassé) : l'opération n'a pas été traitée
  /// et peut être rejouée plus tard. C'est ce qui déclenche le mode hors-ligne.
  final bool reseau;

  /// Corps complet de la réponse d'erreur, pour les refus qui apportent plus qu'un message
  /// (abonnement expiré : plans et façon de payer).
  final Map<String, dynamic>? donnees;

  /// Le jeton n'est plus valable ou le compte n'a plus accès : il faut se reconnecter.
  bool get sessionInvalide => status == 401 || code == 'compte_inactif';

  /// Accès refusé parce que l'abonnement a expiré : seul refus que l'entreprise peut lever elle-même, en payant.
  bool get abonnementExpire => donnees?['motif'] == 'abonnement_expire' && donnees?['abonnement'] is Map;

  factory ApiException.fromDio(DioException e) {
    final data = e.response?.data;
    if (e.response == null) {
      return ApiException(Langue.textes.erreurReseau, reseau: true);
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
      donnees: data is Map ? Map<String, dynamic>.from(data) : null,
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

/// `true` quand le dernier appel au serveur n'a reçu aucune réponse (hors connexion) : mode hors-ligne.
/// Mis à jour par chaque requête, réussie ou non, et par la synchronisation.
final horsLigneProvider = StateProvider<bool>((ref) => false);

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
    if (options.headers['Authorization'] == null && token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }, onResponse: (reponse, handler) {
    if (ref.read(horsLigneProvider)) ref.read(horsLigneProvider.notifier).state = false;
    handler.next(reponse);
  }, onError: (erreur, handler) {
    final reponse = erreur.response;
    // Une réponse d'erreur (401, 422, 500...) prouve que le serveur est joignable ; sans réponse, on est hors ligne.
    final horsLigne = reponse == null;
    if (ref.read(horsLigneProvider) != horsLigne) ref.read(horsLigneProvider.notifier).state = horsLigne;
    final aEnvoyeUnJeton = erreur.requestOptions.headers.containsKey('Authorization');
    final donnees = reponse?.data;
    final refusee = reponse?.statusCode == 401 ||
        (donnees is Map && donnees['code'] == 'compte_inactif');
    if (aEnvoyeUnJeton && refusee) ref.read(sessionRefuseeProvider.notifier).state++;
    handler.next(erreur);
  }));

  return dio;
});
