// Test d'intégration des rapports contre une vraie API AfriStock. Ignoré par défaut.
// Lancer : flutter test test/live_rapports_test.dart --dart-define=API_LIVE=http://127.0.0.1:8080/api/v1
import 'package:afristock/features/auth/auth_repository.dart';
import 'package:afristock/features/clients/clients_repository.dart';
import 'package:afristock/features/rapports/rapports_models.dart';
import 'package:afristock/features/rapports/rapports_repository.dart';
import 'package:afristock/features/stock/models.dart';
import 'package:afristock/features/stock/stock_repository.dart';
import 'package:afristock/features/ventes/ventes_models.dart';
import 'package:afristock/features/ventes/ventes_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

const _live = String.fromEnvironment('API_LIVE');

void main() {
  test('rapports de ventes, stock, dettes et exports PDF / Excel avec la vraie API', () async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final tel = '67${stamp % 10000000}'.padRight(9, '0').substring(0, 9);

    final dio = Dio(BaseOptions(baseUrl: _live, headers: {'Accept': 'application/json'}));
    final inscrit = await ApiAuthRepository(dio).register(
      entrepriseNom: 'Rapports Flutter $stamp', nom: 'Gérante', identifiant: tel, password: 'secret1234',
    );
    dio.options.headers['Authorization'] = 'Bearer ${inscrit.token}';

    final riz = await ApiStockRepository(dio).creerProduit(const ProduitDraft(
      nom: 'Riz 25kg', unite: 'sac', prixAchat: 11000, prixVente: 13500, seuilAlerte: 5, stockInitial: 10,
    ));
    final client = await ApiClientsRepository(dio).creer(nom: 'Chantier Bonabéri');
    final ventes = ApiVentesRepository(dio);
    await ventes.creer(
      uuid: const Uuid().v4(), lignes: [LignePanier(produit: riz, quantite: 2)],
      paiements: const [PaiementSaisi(ModePaiement.especes, 27000)],
    );
    await ventes.creer(
      uuid: const Uuid().v4(), clientId: client.id, lignes: [LignePanier(produit: riz, quantite: 6)],
      paiements: const [PaiementSaisi(ModePaiement.especes, 30000)],
    );

    final rapports = ApiRapportsRepository(dio);
    final jour = PeriodeRapport.aujourdhui();

    final v = await rapports.ventes(jour);
    expect(v.nombreVentes, 2);
    expect(v.chiffreAffaires, 108000);
    expect(v.parProduit.single.quantite, 8);

    final s = await rapports.stock();
    expect(s.bas, 1); // 10 − 8 = 2 sacs, sous le seuil de 5
    expect(s.valeurAchat, 22000);

    final d = await rapports.dettes(jour);
    expect(d.totalDu, 51000);
    expect(d.clients.single.nom, 'Chantier Bonabéri');
    expect(d.totalEncaisse, 57000);

    for (final type in TypeRapport.values) {
      final pdf = await rapports.exporter(type, FormatExport.pdf, jour);
      expect(String.fromCharCodes(pdf.take(5)), '%PDF-', reason: type.code);
      final xlsx = await rapports.exporter(type, FormatExport.xlsx, jour);
      expect(String.fromCharCodes(xlsx.take(2)), 'PK', reason: type.code); // un .xlsx est une archive zip
    }
  }, skip: _live.isEmpty ? 'définir API_LIVE pour exécuter' : false);
}
