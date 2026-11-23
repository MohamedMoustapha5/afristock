import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'abonnement_models.dart';

abstract class AbonnementRepository {
  Future<InfosAbonnement> infos();
}

class ApiAbonnementRepository implements AbonnementRepository {
  ApiAbonnementRepository(this._dio);

  final Dio _dio;

  @override
  Future<InfosAbonnement> infos() => appelApi(() async {
        final r = await _dio.get('/abonnement');
        return InfosAbonnement.fromJson(r.data as Map<String, dynamic>);
      });
}

final abonnementRepositoryProvider =
    Provider<AbonnementRepository>((ref) => ApiAbonnementRepository(ref.watch(dioProvider)));

final infosAbonnementProvider =
    FutureProvider.autoDispose<InfosAbonnement>((ref) => ref.watch(abonnementRepositoryProvider).infos());
