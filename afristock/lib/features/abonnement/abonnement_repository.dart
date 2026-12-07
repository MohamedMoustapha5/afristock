import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'abonnement_models.dart';

abstract class AbonnementRepository {
  Future<InfosAbonnement> infos({String? jeton});

  Future<CheckoutAbonnement> creerPaiement(String plan, {String? jeton});

  Future<String> verifierPaiement(String id, {String? jeton});
}

class ApiAbonnementRepository implements AbonnementRepository {
  ApiAbonnementRepository(this._dio);

  final Dio _dio;

  Options _options(String? jeton) =>
      jeton == null ? Options() : Options(headers: {'Authorization': 'Bearer $jeton'});

  @override
  Future<InfosAbonnement> infos({String? jeton}) => appelApi(() async {
        final r = await _dio.get('/abonnement', options: _options(jeton));
        return InfosAbonnement.fromJson(r.data as Map<String, dynamic>);
      });

  @override
  Future<CheckoutAbonnement> creerPaiement(String plan, {String? jeton}) => appelApi(() async {
        final r = await _dio.post('/abonnement/paiements', data: {'plan': plan}, options: _options(jeton));
        return CheckoutAbonnement.fromJson((r.data as Map<String, dynamic>)['paiement'] as Map<String, dynamic>);
      });

  @override
  Future<String> verifierPaiement(String id, {String? jeton}) => appelApi(() async {
        final r = await _dio.get('/abonnement/paiements/$id', options: _options(jeton));
        return ((r.data as Map<String, dynamic>)['paiement'] as Map<String, dynamic>)['statut'] as String;
      });
}

final abonnementRepositoryProvider =
    Provider<AbonnementRepository>((ref) => ApiAbonnementRepository(ref.watch(dioProvider)));

final infosAbonnementProvider =
    FutureProvider.autoDispose<InfosAbonnement>((ref) => ref.watch(abonnementRepositoryProvider).infos());
