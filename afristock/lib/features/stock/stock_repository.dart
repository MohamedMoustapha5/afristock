import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../hors_ligne/catalogue_local.dart';
import '../hors_ligne/repositories_hors_ligne.dart';
import 'models.dart';

abstract class StockRepository {
  Future<Resultats<Produit>> produits({String? q, String? etat, int? categorieId, bool archives = false, int page = 1});
  Future<Produit> produit(int id);
  Future<Produit> creerProduit(ProduitDraft draft);
  Future<Produit> modifierProduit(int id, ProduitDraft draft);
  Future<Produit> archiver(int id);
  Future<Produit> restaurer(int id);

  Future<List<Categorie>> categories();
  Future<Categorie> creerCategorie(String nom);
  Future<Categorie> renommerCategorie(int id, String nom);
  Future<void> supprimerCategorie(int id);

  Future<Produit> entree({required int produitId, required double quantite, int? prixAchat, String? motif});

  /// [type] : `ajustement` (avec [quantite] signée ou [stockConstate]) ou `casse` ([quantite] positive).
  Future<Produit> ajuster({
    required int produitId,
    required String type,
    required String motif,
    double? quantite,
    double? stockConstate,
  });

  Future<Resultats<Mouvement>> mouvements({int? produitId, int page = 1});
  Future<Alertes> alertes();

  /// Photo du produit (JPEG, PNG ou WebP) ; renvoie la nouvelle adresse de l'image.
  Future<String?> envoyerPhoto(int produitId, Uint8List octets);

  Future<void> supprimerPhoto(int produitId);
}

class ApiStockRepository implements StockRepository {
  ApiStockRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _corps(ProduitDraft d, {required bool creation}) => {
        'nom': d.nom,
        'reference': d.reference,
        'categorie_id': d.categorieId,
        'unite': d.unite,
        'prix_achat': d.prixAchat,
        'prix_vente': d.prixVente,
        'seuil_alerte': d.seuilAlerte,
        if (creation) 'stock_initial': d.stockInitial,
      };

  Produit _produit(Response r) =>
      Produit.fromJson((r.data as Map<String, dynamic>)['data'] as Map<String, dynamic>);

  Resultats<E> _page<E>(Response r, E Function(Map<String, dynamic>) lire) {
    final json = r.data as Map<String, dynamic>;
    final meta = json['meta'] as Map<String, dynamic>;
    return Resultats(
      (json['data'] as List).map((e) => lire(e as Map<String, dynamic>)).toList(),
      page: meta['current_page'] as int,
      derniere: meta['last_page'] as int,
    );
  }

  @override
  Future<Resultats<Produit>> produits({String? q, String? etat, int? categorieId, bool archives = false, int page = 1}) =>
      appelApi(() async => _page(
            await _dio.get('/produits', queryParameters: {
              if (q != null && q.isNotEmpty) 'q': q,
              'etat': ?etat,
              'categorie_id': ?categorieId,
              if (archives) 'archives': 1,
              'page': page,
              'per_page': 30,
            }),
            Produit.fromJson,
          ));

  @override
  Future<Produit> produit(int id) => appelApi(() async => _produit(await _dio.get('/produits/$id')));

  @override
  Future<Produit> creerProduit(ProduitDraft draft) =>
      appelApi(() async => _produit(await _dio.post('/produits', data: _corps(draft, creation: true))));

  @override
  Future<Produit> modifierProduit(int id, ProduitDraft draft) =>
      appelApi(() async => _produit(await _dio.put('/produits/$id', data: _corps(draft, creation: false))));

  @override
  Future<Produit> archiver(int id) => appelApi(() async => _produit(await _dio.delete('/produits/$id')));

  @override
  Future<Produit> restaurer(int id) => appelApi(() async => _produit(await _dio.post('/produits/$id/restaurer')));

  @override
  Future<List<Categorie>> categories() => appelApi(() async {
        final r = await _dio.get('/categories');
        return ((r.data as Map)['data'] as List).map((e) => Categorie.fromJson(e as Map<String, dynamic>)).toList();
      });

  @override
  Future<Categorie> creerCategorie(String nom) => appelApi(() async {
        final r = await _dio.post('/categories', data: {'nom': nom});
        return Categorie.fromJson((r.data as Map)['data'] as Map<String, dynamic>);
      });

  @override
  Future<Categorie> renommerCategorie(int id, String nom) => appelApi(() async {
        final r = await _dio.put('/categories/$id', data: {'nom': nom});
        return Categorie.fromJson((r.data as Map)['data'] as Map<String, dynamic>);
      });

  @override
  Future<void> supprimerCategorie(int id) => appelApi(() => _dio.delete('/categories/$id'));

  Produit _produitMouvement(Response r) =>
      Produit.fromJson((r.data as Map<String, dynamic>)['produit'] as Map<String, dynamic>);

  @override
  Future<Produit> entree({required int produitId, required double quantite, int? prixAchat, String? motif}) =>
      appelApi(() async => _produitMouvement(await _dio.post('/stock/entrees', data: {
            'produit_id': produitId,
            'quantite': quantite,
            'prix_achat': ?prixAchat,
            if (motif != null && motif.isNotEmpty) 'motif': motif,
          })));

  @override
  Future<Produit> ajuster({
    required int produitId,
    required String type,
    required String motif,
    double? quantite,
    double? stockConstate,
  }) =>
      appelApi(() async => _produitMouvement(await _dio.post('/stock/ajustements', data: {
            'produit_id': produitId,
            'type': type,
            'motif': motif,
            'quantite': ?quantite,
            'stock_constate': ?stockConstate,
          })));

  @override
  Future<Resultats<Mouvement>> mouvements({int? produitId, int page = 1}) =>
      appelApi(() async => _page(
            await _dio.get('/stock/mouvements', queryParameters: {
              'produit_id': ?produitId,
              'page': page,
              'per_page': 30,
            }),
            Mouvement.fromJson,
          ));

  @override
  Future<Alertes> alertes() => appelApi(() async {
        final r = await _dio.get('/produits/alertes');
        return Alertes.fromJson(r.data as Map<String, dynamic>);
      });

  @override
  Future<String?> envoyerPhoto(int produitId, Uint8List octets) => appelApi(() async {
        final r = await _dio.post(
          '/produits/$produitId/photo',
          data: FormData.fromMap({'image': MultipartFile.fromBytes(octets, filename: 'photo.jpg')}),
        );
        return (r.data as Map<String, dynamic>)['photo_url'] as String?;
      });

  @override
  Future<void> supprimerPhoto(int produitId) => appelApi(() => _dio.delete('/produits/$produitId/photo'));

  /// Tous les produits actifs (200 par page) : copie gardée sur l'appareil pour vendre sans connexion.
  Future<List<Produit>> catalogueComplet() => appelApi(() async {
        final tous = <Produit>[];
        var page = 1;
        while (true) {
          final r = await _dio.get('/produits', queryParameters: {'page': page, 'per_page': 200});
          final p = _page(r, Produit.fromJson);
          tous.addAll(p.items);
          if (!p.aSuite) return tous;
          page++;
        }
      });
}

/// Accès direct au serveur, sans copie locale : utilisé par la synchronisation.
final stockApiProvider = Provider<ApiStockRepository>((ref) => ApiStockRepository(ref.watch(dioProvider)));

/// Hors ligne, les produits viennent de la copie gardée sur l'appareil (voir `hors_ligne/`).
final stockRepositoryProvider = Provider<StockRepository>(
  (ref) => StockRepositoryHorsLigne(ref.watch(stockApiProvider), ref.watch(catalogueLocalProvider)),
);
