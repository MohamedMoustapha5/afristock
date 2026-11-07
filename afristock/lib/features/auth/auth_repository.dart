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
  });

  Future<Session> me();

  Future<void> logout();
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
  }) =>
      _appel(() async {
        // L'identifiant saisi est un e-mail ou un téléphone : l'API attend deux champs distincts.
        final estEmail = identifiant.contains('@');
        final r = await _dio.post('/auth/register', data: {
          'entreprise_nom': entrepriseNom,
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
}

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => ApiAuthRepository(ref.watch(dioProvider)));
