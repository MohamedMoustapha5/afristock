// Test d'intégration équipe + paramètres contre une vraie API AfriStock. Ignoré par défaut.
// Lancer : flutter test test/live_equipe_test.dart --dart-define=API_LIVE=http://127.0.0.1:8080/api/v1
// (la base doit être migrée et seedée ; le test crée une entreprise de démonstration).
import 'package:afristock/core/api_client.dart';
import 'package:afristock/features/auth/auth_repository.dart';
import 'package:afristock/features/equipe/equipe_repository.dart';
import 'package:afristock/features/parametres/parametres_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

const _live = String.fromEnvironment('API_LIVE');

void main() {
  test('employés et paramètres avec la vraie API', () async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final tel = '65${stamp % 10000000}'.padRight(9, '0').substring(0, 9);

    final dio = Dio(BaseOptions(baseUrl: _live, headers: {'Accept': 'application/json'}));
    final inscrit = await ApiAuthRepository(dio).register(
      entrepriseNom: 'Equipe Flutter $stamp', nom: 'Gérante', identifiant: tel, password: 'secret1234',
    );
    dio.options.headers['Authorization'] = 'Bearer ${inscrit.token}';

    final equipe = ApiEquipeRepository(dio);
    expect((await equipe.employes()).single.estProprietaire, isTrue);

    final vendeur = await equipe.creer(
      nom: 'Awa', identifiant: 'awa$stamp@demo.test', password: 'secret1234', role: 'vendeur',
    );
    expect(vendeur.roleCode, 'vendeur');
    expect(vendeur.email, 'awa$stamp@demo.test');
    expect(vendeur.actif, isTrue);

    // L'essai gratuit est limité à 2 utilisateurs : le 3e est refusé avec le code du plan.
    await expectLater(
      equipe.creer(nom: 'Trop', identifiant: 'trop$stamp@demo.test', password: 'secret1234', role: 'comptable'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'limite_plan')),
    );

    final modifie = await equipe.modifier(vendeur.id, role: 'magasinier', actif: false);
    expect(modifie.roleCode, 'magasinier');
    expect(modifie.actif, isFalse);

    final proprio = (await equipe.employes()).firstWhere((e) => e.estProprietaire);
    await expectLater(equipe.modifier(proprio.id, actif: false), throwsA(isA<ApiException>()));

    final params = ApiParametresRepository(dio);
    final avant = await params.lire();
    expect(avant.tauxTva, 19.25);
    expect(avant.prefixeFacture, 'FAC');

    final apres = await params.enregistrer(Parametres(
      nom: 'Chez Awa $stamp', adresse: 'Douala', tauxTva: 18.5, prefixeFacture: 'AWA',
      seuilAlerteDefaut: 3, mentionsLegales: 'Merci',
    ));
    expect(apres.tauxTva, 18.5);
    expect((await params.lire()).nom, 'Chez Awa $stamp');
    expect((await params.lire()).mentionsLegales, 'Merci');

    await expectLater(
      params.enregistrer(Parametres(nom: 'X', tauxTva: 150, prefixeFacture: 'AWA', seuilAlerteDefaut: 3)),
      throwsA(isA<ApiException>().having((e) => e.fieldErrors.containsKey('taux_tva'), 'taux_tva', isTrue)),
    );
  }, skip: _live.isEmpty ? 'définir API_LIVE pour exécuter' : false);
}
