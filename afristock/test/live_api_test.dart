// Test d'intégration contre une vraie API AfriStock. Ignoré par défaut.
// Lancer : flutter test test/live_api_test.dart --dart-define=API_LIVE=http://127.0.0.1:8080/api/v1
// (la base doit être migrée et seedée ; le test crée une entreprise de démonstration).
import 'package:afristock/core/api_client.dart';
import 'package:afristock/core/token_storage.dart';
import 'package:afristock/features/auth/auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _live = String.fromEnvironment('API_LIVE');

void main() {
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final telephone = '69${stamp % 10000000}'.padRight(9, '0').substring(0, 9);

  late ProviderContainer container;
  late MemoryTokenStorage storage;

  setUp(() {
    storage = MemoryTokenStorage();
    container = ProviderContainer(overrides: [
      tokenStorageProvider.overrideWithValue(storage),
      dioProvider.overrideWithValue(Dio(BaseOptions(
        baseUrl: _live,
        headers: {'Accept': 'application/json'},
        validateStatus: null,
      ))
        ..interceptors.add(InterceptorsWrapper(onRequest: (o, h) async {
          final t = await storage.read();
          if (t != null) o.headers['Authorization'] = 'Bearer $t';
          h.next(o);
        }))),
    ]);
  });

  tearDown(() => container.dispose());

  test('inscription, profil, déconnexion et connexion avec la vraie API', () async {
    final repo = container.read(authRepositoryProvider);

    final inscrit = await repo.register(
      entrepriseNom: 'Boutique Flutter $stamp',
      nom: 'Testeur',
      identifiant: telephone,
      password: 'secret1234',
    );
    expect(inscrit.session.roleCode, 'proprietaire');
    expect(inscrit.session.abonnementStatut, 'essai');
    expect(inscrit.session.peut('parametres.gerer'), isTrue);
    expect(inscrit.session.joursRestants(), inInclusiveRange(13, 14));

    await storage.write(inscrit.token);
    expect((await repo.me()).userNom, 'Testeur');

    await repo.logout();
    await expectLater(repo.me(), throwsA(isA<ApiException>()));
    await storage.clear();

    final connecte = await repo.login(identifiant: telephone, password: 'secret1234');
    expect(connecte.session.entrepriseNom, 'Boutique Flutter $stamp');

    await expectLater(
      repo.login(identifiant: telephone, password: 'mauvais'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'identifiants_invalides')),
    );
  }, skip: _live.isEmpty ? 'définir API_LIVE pour exécuter' : false);
}
