import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'equipe_models.dart';

abstract class EquipeRepository {
  Future<List<Employe>> employes();

  Future<Employe> creer({
    required String nom,
    required String identifiant,
    required String password,
    required String role,
  });

  /// Seuls les champs renseignés sont modifiés.
  Future<Employe> modifier(int id, {String? nom, String? role, bool? actif, String? password});
}

class ApiEquipeRepository implements EquipeRepository {
  ApiEquipeRepository(this._dio);

  final Dio _dio;

  Employe _employe(Response r) =>
      Employe.fromJson((r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>);

  @override
  Future<List<Employe>> employes() => appelApi(() async {
        final r = await _dio.get('/employes');
        return ((r.data as Map)['data'] as List).map((e) => Employe.fromJson(e as Map<String, dynamic>)).toList();
      });

  @override
  Future<Employe> creer({
    required String nom,
    required String identifiant,
    required String password,
    required String role,
  }) =>
      appelApi(() async => _employe(await _dio.post('/employes', data: {
            'nom': nom,
            // Un « @ » désigne un e-mail ; sinon c'est un numéro de téléphone.
            if (identifiant.contains('@')) 'email': identifiant else 'telephone': identifiant,
            'password': password,
            'role': role,
          })));

  @override
  Future<Employe> modifier(int id, {String? nom, String? role, bool? actif, String? password}) =>
      appelApi(() async => _employe(await _dio.put('/employes/$id', data: {
            'nom': ?nom,
            'role': ?role,
            if (actif != null) 'statut': actif ? 'actif' : 'desactive',
            'password': ?password,
          })));
}

final equipeRepositoryProvider =
    Provider<EquipeRepository>((ref) => ApiEquipeRepository(ref.watch(dioProvider)));

final employesProvider = FutureProvider.autoDispose<List<Employe>>(
  (ref) => ref.watch(equipeRepositoryProvider).employes(),
);
