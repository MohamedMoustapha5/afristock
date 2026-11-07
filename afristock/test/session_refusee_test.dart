import 'dart:convert';
import 'dart:typed_data';

import 'package:afristock/core/api_client.dart';
import 'package:afristock/core/token_storage.dart';
import 'package:afristock/features/auth/auth_controller.dart';
import 'package:afristock/features/auth/auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fakes.dart';

/// Faux serveur HTTP : répond toujours avec le statut et le corps donnés.
class _Reponse implements HttpClientAdapter {
  _Reponse(this.statut, this.corps);

  final int statut;
  final Map<String, dynamic> corps;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromString(jsonEncode(corps), statut, headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      });

  @override
  void close({bool force = false}) {}
}

void main() {
  Future<(ProviderContainer, MemoryTokenStorage)> demarrer(_Reponse serveur, {String? jeton = 'jeton'}) async {
    final storage = MemoryTokenStorage(jeton);
    final container = ProviderContainer(overrides: [
      tokenStorageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(FakeAuthRepository(sessionRole('proprietaire'))),
    ]);
    addTearDown(container.dispose);
    container.read(dioProvider).httpClientAdapter = serveur;
    await container.read(authControllerProvider.future);
    return (container, storage);
  }

  test('un 401 en cours d\'usage déconnecte et efface le jeton', () async {
    final (container, storage) = await demarrer(_Reponse(401, {'message': 'Unauthenticated.'}));
    expect(container.read(authControllerProvider).valueOrNull, isNotNull);

    await expectLater(
      appelApi(() => container.read(dioProvider).get('/produits')),
      throwsA(isA<ApiException>().having((e) => e.sessionInvalide, 'sessionInvalide', isTrue)),
    );
    await Future<void>.delayed(Duration.zero);

    expect(container.read(authControllerProvider).valueOrNull, isNull);
    expect(await storage.read(), isNull);
  });

  test('un abonnement expiré (403 compte_inactif) déconnecte aussi', () async {
    final (container, storage) = await demarrer(
      _Reponse(403, {'message': 'Abonnement expiré.', 'code': 'compte_inactif'}),
    );

    await expectLater(appelApi(() => container.read(dioProvider).get('/produits')), throwsA(isA<ApiException>()));
    await Future<void>.delayed(Duration.zero);

    expect(container.read(authControllerProvider).valueOrNull, isNull);
    expect(await storage.read(), isNull);
  });

  test('un refus de permission (403 permission_refusee) ne déconnecte pas', () async {
    final (container, storage) = await demarrer(
      _Reponse(403, {'message': 'Action non autorisée.', 'code': 'permission_refusee'}),
    );

    await expectLater(
      appelApi(() => container.read(dioProvider).get('/employes')),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'permission_refusee')),
    );
    await Future<void>.delayed(Duration.zero);

    expect(container.read(authControllerProvider).valueOrNull, isNotNull);
    expect(await storage.read(), 'jeton');
  });

  test('une erreur de validation (422) ne déconnecte pas et expose les champs', () async {
    final (container, _) = await demarrer(_Reponse(422, {
      'message': 'Invalide.',
      'errors': {'nom': ['Obligatoire.']},
    }));

    await expectLater(
      appelApi(() => container.read(dioProvider).post('/produits')),
      throwsA(isA<ApiException>().having((e) => e.fieldErrors['nom'], 'nom', 'Obligatoire.')),
    );
    await Future<void>.delayed(Duration.zero);

    expect(container.read(authControllerProvider).valueOrNull, isNotNull);
  });

  test('un mauvais mot de passe à la connexion (401 sans jeton) ne déclenche pas de déconnexion', () async {
    final (container, _) = await demarrer(_Reponse(401, {'message': 'Identifiants invalides.'}), jeton: null);
    expect(container.read(authControllerProvider).valueOrNull, isNull);

    await expectLater(appelApi(() => container.read(dioProvider).post('/auth/login')), throwsA(isA<ApiException>()));
    expect(container.read(sessionRefuseeProvider), 0);
  });
}
