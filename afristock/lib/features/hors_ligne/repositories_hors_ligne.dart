import 'dart:typed_data';

import '../../core/api_client.dart';
import '../clients/clients_models.dart';
import '../clients/clients_repository.dart';
import '../stock/models.dart';
import '../stock/stock_repository.dart';
import '../ventes/ventes_models.dart';
import '../ventes/ventes_repository.dart';
import 'catalogue_local.dart';
import 'hors_ligne_models.dart';

/// Produits : les données du serveur quand il répond, sinon la copie gardée sur l'appareil.
class StockRepositoryHorsLigne implements StockRepository {
  StockRepositoryHorsLigne(this._api, this._catalogue);

  final StockRepository _api;
  final CatalogueLocal _catalogue;

  @override
  Future<Resultats<Produit>> produits({String? q, String? etat, int? categorieId, bool archives = false, int page = 1}) async {
    try {
      return await _api.produits(q: q, etat: etat, categorieId: categorieId, archives: archives, page: page);
    } on ApiException catch (e) {
      final copie = e.reseau && !archives ? await _catalogue.produits() : null;
      if (copie == null) rethrow;
      return _filtrer(copie, q: q, etat: etat, categorieId: categorieId, page: page);
    }
  }

  /// Même logique que le serveur : recherche sur le nom et la référence, filtres d'état et de catégorie, 30 par page.
  static Resultats<Produit> _filtrer(List<Produit> tous, {String? q, String? etat, int? categorieId, int page = 1}) {
    final motif = (q ?? '').trim().toLowerCase();
    final actifs = tous.where((p) {
      if (!p.actif) return false;
      if (categorieId != null && p.categorieId != categorieId) return false;
      if (motif.isNotEmpty && !('${p.nom} ${p.reference ?? ''}'.toLowerCase().contains(motif))) return false;
      return switch (etat) {
        'rupture' => p.etat == EtatStock.rupture,
        'bas' => p.etat == EtatStock.bas,
        'alerte' => p.etat != EtatStock.ok,
        'ok' => p.etat == EtatStock.ok,
        _ => true,
      };
    }).toList()
      ..sort((a, b) => a.nom.toLowerCase().compareTo(b.nom.toLowerCase()));

    const taille = 30;
    final derniere = actifs.isEmpty ? 1 : (actifs.length / taille).ceil();
    final debut = (page - 1) * taille;
    final items = debut >= actifs.length ? <Produit>[] : actifs.sublist(debut, (debut + taille).clamp(0, actifs.length));
    return Resultats(items, page: page, derniere: derniere);
  }

  @override
  Future<Produit> produit(int id) => _api.produit(id);

  @override
  Future<Produit> creerProduit(ProduitDraft draft) => _api.creerProduit(draft);

  @override
  Future<Produit> modifierProduit(int id, ProduitDraft draft) => _api.modifierProduit(id, draft);

  @override
  Future<Produit> archiver(int id) => _api.archiver(id);

  @override
  Future<Produit> restaurer(int id) => _api.restaurer(id);

  @override
  Future<List<Categorie>> categories() => _api.categories();

  @override
  Future<Categorie> creerCategorie(String nom) => _api.creerCategorie(nom);

  @override
  Future<Categorie> renommerCategorie(int id, String nom) => _api.renommerCategorie(id, nom);

  @override
  Future<void> supprimerCategorie(int id) => _api.supprimerCategorie(id);

  @override
  Future<Produit> entree({required int produitId, required double quantite, int? prixAchat, String? motif}) =>
      _api.entree(produitId: produitId, quantite: quantite, prixAchat: prixAchat, motif: motif);

  @override
  Future<Produit> ajuster({required int produitId, required String type, required String motif, double? quantite, double? stockConstate}) =>
      _api.ajuster(produitId: produitId, type: type, motif: motif, quantite: quantite, stockConstate: stockConstate);

  @override
  Future<Resultats<Mouvement>> mouvements({int? produitId, int page = 1}) => _api.mouvements(produitId: produitId, page: page);

  @override
  Future<Alertes> alertes() => _api.alertes();

  @override
  Future<String?> envoyerPhoto(int produitId, Uint8List octets) => _api.envoyerPhoto(produitId, octets);

  @override
  Future<void> supprimerPhoto(int produitId) => _api.supprimerPhoto(produitId);
}

/// Clients : copie locale quand il n'y a pas de connexion (recherche par nom ou téléphone).
class ClientsRepositoryHorsLigne implements ClientsRepository {
  ClientsRepositoryHorsLigne(this._api, this._catalogue);

  final ClientsRepository _api;
  final CatalogueLocal _catalogue;

  @override
  Future<Resultats<Client>> clients({String? q, bool debiteurs = false, int page = 1}) async {
    try {
      return await _api.clients(q: q, debiteurs: debiteurs, page: page);
    } on ApiException catch (e) {
      final copie = e.reseau ? await _catalogue.clients() : null;
      if (copie == null) rethrow;
      final motif = (q ?? '').trim().toLowerCase();
      final liste = copie.where((c) {
        if (debiteurs && !c.doitDeLArgent) return false;
        return motif.isEmpty || '${c.nom} ${c.telephone ?? ''}'.toLowerCase().contains(motif);
      }).toList()
        ..sort((a, b) => debiteurs ? b.soldeDette.compareTo(a.soldeDette) : a.nom.toLowerCase().compareTo(b.nom.toLowerCase()));
      return Resultats(liste.take(50).toList(), page: 1, derniere: 1);
    }
  }

  @override
  Future<Client> creer({required String nom, String? telephone, String? adresse}) => _api.creer(nom: nom, telephone: telephone, adresse: adresse);

  @override
  Future<Client> modifier(int id, {required String nom, String? telephone, String? adresse}) =>
      _api.modifier(id, nom: nom, telephone: telephone, adresse: adresse);

  @override
  Future<FicheClient> fiche(int id) => _api.fiche(id);

  @override
  Future<Resultats<Vente>> ventes(int clientId, {int page = 1}) => _api.ventes(clientId, page: page);

  @override
  Future<ResultatRemboursement> rembourser({
    required int clientId,
    required String uuid,
    required int montant,
    required ModePaiement mode,
    String? reference,
  }) =>
      _api.rembourser(clientId: clientId, uuid: uuid, montant: montant, mode: mode, reference: reference);

  @override
  Future<ResumeDettes> resume() => _api.resume();
}

/// Ventes : sans connexion, la vente est gardée sur l'appareil et renvoyée plus tard (VEN-12).
/// Seul le **défaut de réseau** déclenche ce mode ; un refus du serveur (stock insuffisant…) reste une erreur normale.
class VentesRepositoryHorsLigne implements VentesRepository {
  VentesRepositoryHorsLigne(this._api, this._catalogue, this._proprietaire, this._ajouter);

  final VentesRepository _api;
  final CatalogueLocal _catalogue;
  final String? _proprietaire;
  final Future<void> Function(OperationEnAttente) _ajouter;

  @override
  Future<Vente> creer({
    required String uuid,
    required List<LignePanier> lignes,
    required List<PaiementSaisi> paiements,
    int remise = 0,
    int? clientId,
  }) async {
    try {
      return await _api.creer(uuid: uuid, lignes: lignes, paiements: paiements, remise: remise, clientId: clientId);
    } on ApiException catch (e) {
      if (!e.reseau || _proprietaire == null) rethrow;

      final sousTotal = lignes.fold<int>(0, (s, l) => s + l.total);
      final total = (sousTotal - remise).clamp(0, sousTotal);
      final clientNom = clientId == null ? null : (await _catalogue.clients())?.where((c) => c.id == clientId).firstOrNull?.nom;
      final hors = VenteHorsLigne(
        lignes: [for (final l in lignes) LigneHorsLigne.depuis(l)],
        paiements: paiements,
        total: total,
        remise: remise,
        clientId: clientId,
        clientNom: clientNom,
      );
      final maintenant = DateTime.now();

      await _ajouter(OperationEnAttente(id: uuid, proprietaire: _proprietaire, creeLe: maintenant, vente: hors));
      await _catalogue.retirerStock({for (final l in lignes) l.produit.id: l.quantite});

      return Vente(
        id: 0,
        uuid: uuid,
        numero: '',
        date: maintenant,
        statut: hors.reste == 0 ? StatutVente.soldee : (hors.paye > 0 ? StatutVente.partielle : StatutVente.impayee),
        sousTotal: sousTotal,
        remise: remise,
        total: total,
        tauxTva: 0,
        tva: 0,
        totalHt: total,
        montantPaye: hors.paye,
        resteAPayer: hors.reste,
        clientId: clientId,
        clientNom: clientNom,
      );
    }
  }

  @override
  Future<Resultats<Vente>> ventes({DateTime? du, DateTime? au, String? statut, int page = 1}) =>
      _api.ventes(du: du, au: au, statut: statut, page: page);

  @override
  Future<Vente> vente(int id) => _api.vente(id);

  @override
  Future<Vente> annuler(int id, String motif) => _api.annuler(id, motif);

  @override
  Future<Uint8List> pdf(int id) => _api.pdf(id);

  @override
  Future<Encaissements> encaissements({DateTime? du, DateTime? au}) => _api.encaissements(du: du, au: au);
}
