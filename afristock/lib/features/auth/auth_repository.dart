import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'session.dart';

abstract class AuthRepository {
  Future<AuthResult> login({required String identifiant, required String password});

  Future<AuthResult> register({
    required String entrepriseNom,
    required String nom,
    required String identifiant,
    required String password,
    String? typeActivite,
  });

  Future<Session> me();

  Future<void> logout();

  /// Demande un code de réinitialisation (envoyé par e-mail). Renvoie le message du serveur,
  /// identique que le compte existe ou non.
  Future<String> demanderCode(String identifiant);

  /// Change le mot de passe avec le code reçu ; toutes les sessions ouvertes sont fermées.
  Future<void> reinitialiserMotDePasse({required String identifiant, required String code, required String password});
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._dio);

  final Dio _dio;

  Future<T> _appel<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  AuthResult _result(Map<String, dynamic> json) =>
      AuthResult(json['token'] as String, Session.fromJson(json));

  @override
  Future<AuthResult> login({required String identifiant, required String password}) =>
      _appel(() async {
        final r = await _dio.post('/auth/login',
            data: {'identifiant': identifiant, 'password': password});
        return _result(r.data as Map<String, dynamic>);
      });

  @override
  Future<AuthResult> register({
    required String entrepriseNom,
    required String nom,
    required String identifiant,
    required String password,
    String? typeActivite,
  }) =>
      _appel(() async {
        // L'identifiant saisi est un e-mail ou un téléphone : l'API attend deux champs distincts.
        final estEmail = identifiant.contains('@');
        final r = await _dio.post('/auth/register', data: {
          'entreprise_nom': entrepriseNom,
          'type_activite': ?typeActivite,
          'nom': nom,
          if (estEmail) 'email': identifiant.trim() else 'telephone': identifiant.trim(),
          'password': password,
          'password_confirmation': password,
        });
        return _result(r.data as Map<String, dynamic>);
      });

  @override
  Future<Session> me() => _appel(() async {
        final r = await _dio.get('/auth/me');
        return Session.fromJson(r.data as Map<String, dynamic>);
      });

  @override
  Future<void> logout() => _appel(() => _dio.post('/auth/logout'));

  @override
  Future<String> demanderCode(String identifiant) => _appel(() async {
        final r = await _dio.post('/auth/mot-de-passe-oublie', data: {'identifiant': identifiant.trim()});
        return (r.data as Map<String, dynamic>)['message'] as String;
      });

  @override
  Future<void> reinitialiserMotDePasse({required String identifiant, required String code, required String password}) =>
      _appel(() => _dio.post('/auth/reinitialiser-mot-de-passe', data: {
            'identifiant': identifiant.trim(),
            'code': code.trim(),
            'password': password,
            'password_confirmation': password,
          }));
}

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => ApiAuthRepository(ref.watch(dioProvider)));
