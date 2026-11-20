import 'package:dio/dio.dart';
import 'package:afristock/core/stockage_local.dart';
import 'package:afristock/features/hors_ligne/synchroniseur.dart';
import 'package:afristock/features/notifications/notifications_models.dart';
import 'package:afristock/features/notifications/notifications_repository.dart';
import 'package:afristock/core/langue.dart';
import 'dart:typed_data';

import 'package:afristock/app.dart';
import 'package:afristock/core/api_client.dart';
import 'package:afristock/core/token_storage.dart';
import 'package:afristock/features/auth/auth_repository.dart';
import 'package:afristock/features/auth/session.dart';
import 'package:afristock/features/clients/clients_models.dart';
import 'package:afristock/features/clients/clients_repository.dart';
import 'package:afristock/features/equipe/equipe_models.dart';
import 'package:afristock/features/equipe/equipe_repository.dart';
import 'package:afristock/features/journal/journal_models.dart';
import 'package:afristock/features/journal/journal_repository.dart';
import 'package:afristock/features/parametres/parametres_repository.dart';
import 'package:afristock/features/stock/models.dart';
import 'package:afristock/features/stock/stock_repository.dart';
import 'package:afristock/features/rapports/rapports_models.dart';
import 'package:afristock/features/rapports/rapports_repository.dart';
import 'package:afristock/features/dashboard/dashboard_models.dart';
import 'package:afristock/features/dashboard/dashboard_repository.dart';
import 'package:afristock/features/ventes/vente_detail_page.dart';
import 'package:afristock/features/ventes/ventes_models.dart';
import 'package:afristock/features/ventes/ventes_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Session sessionRole(String code, {String entreprise = 'Boutique Mama'}) {
  final (nom, permissions) = switch (code) {
    'vendeur' => ('Vendeur / Caissier', ['produits.voir', 'ventes.creer', 'ventes.voir', 'ventes.annuler', 'clients.voir', 'clients.gerer', 'dettes.gerer']),
    'magasinier' => ('Magasinier', ['produits.voir', 'produits.gerer', 'stock.gerer']),
    'comptable' => ('Comptable', ['ventes.voir', 'ventes.voir_toutes', 'clients.voir', 'dettes.gerer', 'rapports.voir', 'rapports.exporter']),
    _ => ('Propriétaire', ['*']),
  };
  return Session(
    userNom: 'Utilisateur Test',
    roleCode: code,
    roleNom: nom,
    permissions: permissions,
    entrepriseNom: entreprise,
    abonnementStatut: 'essai',
    abonnementPlan: 'Essai gratuit',
  );
}

/// Connecté d'office avec la session donnée (le jeton existe, `me()` répond).
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository(this.session);

  Session session;

  @override
  Future<AuthResult> login({required String identifiant, required String password}) async =>
      AuthResult('jeton', session);

  @override
  Future<AuthResult> register({
    required String entrepriseNom,
    required String nom,
    required String identifiant,
    required String password,
    String? typeActivite,
  }) async =>
      AuthResult('jeton', session);

  @override
  Future<Session> me() async => session;

  @override
  Future<void> logout() async {}

  final List<String> appelsMotDePasse = [];
  ApiException? erreurCode;

  @override
  Future<String> demanderCode(String identifiant) async {
    appelsMotDePasse.add('demande $identifiant');
    return 'Si un compte est associé à cet identifiant, un code de réinitialisation vient d\'être envoyé à son adresse e-mail.';
  }

  @override
  Future<void> reinitialiserMotDePasse({required String identifiant, required String code, required String password}) async {
    appelsMotDePasse.add('reinit $identifiant $code $password');
    if (erreurCode != null) throw erreurCode!;
  }
}

Produit unProduit(
  int id,
  String nom, {
  double stock = 10,
  double seuil = 5,
  String unite = 'pièce',
  int prixVente = 1000,
  int? prixAchat = 700,
  String? reference,
  String? categorie,
  bool actif = true,
}) =>
    Produit(
      id: id,
      nom: nom,
      reference: reference,
      unite: unite,
      prixAchat: prixAchat,
      prixVente: prixVente,
      stockActuel: stock,
      seuilAlerte: seuil,
      etat: _etat(stock, seuil),
      actif: actif,
      categorieId: categorie == null ? null : 1,
      categorieNom: categorie,
    );

EtatStock _etat(double stock, double seuil) =>
    stock <= 0 ? EtatStock.rupture : (seuil > 0 && stock <= seuil ? EtatStock.bas : EtatStock.ok);

/// Dépôt en mémoire qui reproduit les règles du serveur (rupture, stock insuffisant…).
class FakeStockRepository implements StockRepository {
  FakeStockRepository({List<Produit>? produits, List<Categorie>? categories})
      : items = produits ?? [],
        cats = categories ?? [];

  List<Produit> items;
  List<Categorie> cats;
  final List<String> appels = [];
  final List<Mouvement> historique = [];
  ApiException? erreur;
  int _prochainId = 100;

  void _remplacer(Produit p) => items = [for (final i in items) i.id == p.id ? p : i];

  Produit _trouver(int id) => items.firstWhere((p) => p.id == id);

  Produit _avecStock(Produit p, double stock, {int? prixAchat}) => Produit(
        id: p.id, nom: p.nom, reference: p.reference, unite: p.unite,
        prixAchat: prixAchat ?? p.prixAchat, prixVente: p.prixVente,
        stockActuel: stock, seuilAlerte: p.seuilAlerte, etat: _etat(stock, p.seuilAlerte),
        actif: p.actif, categorieId: p.categorieId, categorieNom: p.categorieNom,
      );

  @override
  Future<Resultats<Produit>> produits({String? q, String? etat, int? categorieId, bool archives = false, int page = 1}) async {
    appels.add('produits q=${q ?? ''} etat=${etat ?? '-'} archives=$archives');
    if (erreur != null) throw erreur!;
    final liste = items.where((p) {
      if (p.actif == archives) return false;
      if (categorieId != null && p.categorieId != categorieId) return false;
      if (q != null && q.isNotEmpty && !'${p.nom} ${p.reference ?? ''}'.toLowerCase().contains(q.toLowerCase())) {
        return false;
      }
      return switch (etat) {
        'alerte' => p.etat != EtatStock.ok,
        'rupture' => p.etat == EtatStock.rupture,
        _ => true,
      };
    }).toList();
    return Resultats(liste, page: 1, derniere: 1);
  }

  @override
  Future<Produit> produit(int id) async => _trouver(id);

  @override
  Future<Produit> creerProduit(ProduitDraft d) async {
    appels.add('creer ${d.nom} vente=${d.prixVente} stock=${d.stockInitial}');
    if (erreur != null) throw erreur!;
    final p = Produit(
      id: _prochainId++, nom: d.nom, reference: d.reference, unite: d.unite,
      prixAchat: d.prixAchat, prixVente: d.prixVente, stockActuel: d.stockInitial,
      seuilAlerte: d.seuilAlerte ?? 5, etat: _etat(d.stockInitial, d.seuilAlerte ?? 5), actif: true,
    );
    items = [...items, p];
    return p;
  }

  @override
  Future<Produit> modifierProduit(int id, ProduitDraft d) async {
    appels.add('modifier $id ${d.nom}');
    final a = _trouver(id);
    final p = Produit(
      id: id, nom: d.nom, reference: d.reference, unite: d.unite, prixAchat: d.prixAchat,
      prixVente: d.prixVente, stockActuel: a.stockActuel, seuilAlerte: d.seuilAlerte ?? a.seuilAlerte,
      etat: _etat(a.stockActuel, d.seuilAlerte ?? a.seuilAlerte), actif: a.actif,
    );
    _remplacer(p);
    return p;
  }

  Produit _actif(int id, bool actif) {
    final a = _trouver(id);
    final p = Produit(
      id: a.id, nom: a.nom, reference: a.reference, unite: a.unite, prixAchat: a.prixAchat,
      prixVente: a.prixVente, stockActuel: a.stockActuel, seuilAlerte: a.seuilAlerte,
      etat: a.etat, actif: actif, categorieId: a.categorieId, categorieNom: a.categorieNom,
    );
    _remplacer(p);
    return p;
  }

  @override
  Future<Produit> archiver(int id) async {
    appels.add('archiver $id');
    return _actif(id, false);
  }

  @override
  Future<Produit> restaurer(int id) async {
    appels.add('restaurer $id');
    return _actif(id, true);
  }

  @override
  Future<List<Categorie>> categories() async => cats;

  @override
  Future<Categorie> creerCategorie(String nom) async {
    appels.add('categorie+ $nom');
    final c = Categorie(id: _prochainId++, nom: nom);
    cats = [...cats, c];
    return c;
  }

  @override
  Future<Categorie> renommerCategorie(int id, String nom) async {
    appels.add('categorie~ $id $nom');
    cats = [for (final c in cats) c.id == id ? Categorie(id: id, nom: nom) : c];
    return cats.firstWhere((c) => c.id == id);
  }

  @override
  Future<void> supprimerCategorie(int id) async {
    appels.add('categorie- $id');
    cats = cats.where((c) => c.id != id).toList();
  }

  void _noter(Produit p, TypeMouvement t, double delta, String? motif) => historique.insert(
        0,
        Mouvement(
          id: historique.length + 1, type: t, quantite: delta, stockApres: p.stockActuel + delta,
          date: DateTime(2026, 11, 6, 9, 30), motif: motif, utilisateur: 'Utilisateur Test',
        ),
      );

  @override
  Future<Produit> entree({required int produitId, required double quantite, int? prixAchat, String? motif}) async {
    appels.add('entree $produitId $quantite prix=$prixAchat motif=${motif ?? ''}');
    if (erreur != null) throw erreur!;
    final p = _trouver(produitId);
    _noter(p, TypeMouvement.entree, quantite, motif);
    final nouveau = _avecStock(p, p.stockActuel + quantite, prixAchat: prixAchat);
    _remplacer(nouveau);
    return nouveau;
  }

  @override
  Future<Produit> ajuster({
    required int produitId,
    required String type,
    required String motif,
    double? quantite,
    double? stockConstate,
  }) async {
    appels.add('ajuster $produitId $type q=$quantite constate=$stockConstate motif=$motif');
    final p = _trouver(produitId);
    final delta = type == 'casse' ? -quantite! : (stockConstate != null ? stockConstate - p.stockActuel : quantite!);
    if (p.stockActuel + delta < 0) {
      throw ApiException('Validation', status: 422, fieldErrors: {'quantite': 'Stock insuffisant.'});
    }
    _noter(p, type == 'casse' ? TypeMouvement.casse : TypeMouvement.ajustement, delta, motif);
    final nouveau = _avecStock(p, p.stockActuel + delta);
    _remplacer(nouveau);
    return nouveau;
  }

  @override
  Future<Resultats<Mouvement>> mouvements({int? produitId, int page = 1}) async =>
      Resultats(historique, page: 1, derniere: 1);

  final Map<int, Uint8List> photos = {};

  @override
  Future<String?> envoyerPhoto(int produitId, Uint8List octets) async {
    appels.add('photo+ $produitId ${octets.length}');
    if (erreur != null) throw erreur!;
    photos[produitId] = octets;
    final url = '/api/v1/produits/$produitId/photo?v=${photos.length}';
    final p = items.firstWhere((i) => i.id == produitId);
    _remplacer(Produit(
      id: p.id, nom: p.nom, unite: p.unite, prixVente: p.prixVente, stockActuel: p.stockActuel, seuilAlerte: p.seuilAlerte, etat: p.etat,
      actif: p.actif, reference: p.reference, prixAchat: p.prixAchat, categorieId: p.categorieId, categorieNom: p.categorieNom, photoUrl: url,
    ));
    return url;
  }

  @override
  Future<void> supprimerPhoto(int produitId) async {
    appels.add('photo- $produitId');
    photos.remove(produitId);
  }

  @override
  Future<Alertes> alertes() async {
    final actifs = items.where((p) => p.actif);
    final ruptures = actifs.where((p) => p.etat == EtatStock.rupture).toList();
    final bas = actifs.where((p) => p.etat == EtatStock.bas).toList();
    return Alertes(
      ruptures: ruptures.length, bas: bas.length, produitsEnRupture: ruptures, produitsBas: bas,
    );
  }
}

/// Équipe en mémoire, avec les règles du serveur (limite du plan, propriétaire intouchable).
class FakeEquipeRepository implements EquipeRepository {
  FakeEquipeRepository({List<Employe>? employes, this.maxUtilisateurs = 99})
      : items = employes ??
            [
              const Employe(id: 1, nom: 'Mama Ngo', email: 'gerant@x.cm', roleCode: 'proprietaire', roleNom: 'Propriétaire', actif: true),
              const Employe(id: 2, nom: 'Awa Vendeuse', email: 'awa@x.cm', roleCode: 'vendeur', roleNom: 'Vendeur / Caissier', actif: true),
            ];

  List<Employe> items;
  final int maxUtilisateurs;
  final List<String> appels = [];
  int _prochainId = 50;

  static String _libelle(String code) =>
      rolesAttribuables.firstWhere((r) => r.$1 == code).$2;

  @override
  Future<List<Employe>> employes() async => items;

  @override
  Future<Employe> creer({
    required String nom,
    required String identifiant,
    required String password,
    required String role,
  }) async {
    appels.add('creer $nom $identifiant $role');
    if (items.where((e) => e.actif).length >= maxUtilisateurs) {
      throw ApiException('Votre plan est limité à $maxUtilisateurs utilisateur(s).', status: 422, code: 'limite_plan');
    }
    if (items.any((e) => e.contact == identifiant)) {
      throw ApiException('Validation', status: 422, fieldErrors: {
        identifiant.contains('@') ? 'email' : 'telephone': 'Cet identifiant est déjà utilisé.',
      });
    }
    final e = Employe(
      id: _prochainId++, nom: nom, roleCode: role, roleNom: _libelle(role), actif: true,
      email: identifiant.contains('@') ? identifiant : null,
      telephone: identifiant.contains('@') ? null : identifiant,
    );
    items = [...items, e];
    return e;
  }

  @override
  Future<Employe> modifier(int id, {String? nom, String? role, bool? actif, String? password}) async {
    appels.add('modifier $id nom=$nom role=$role actif=$actif mdp=${password != null}');
    final a = items.firstWhere((e) => e.id == id);
    final e = Employe(
      id: a.id, nom: nom ?? a.nom, email: a.email, telephone: a.telephone,
      roleCode: role ?? a.roleCode, roleNom: role == null ? a.roleNom : _libelle(role), actif: actif ?? a.actif,
    );
    items = [for (final i in items) i.id == id ? e : i];
    return e;
  }
}

class FakeParametresRepository implements ParametresRepository {
  FakeParametresRepository({this.onEnregistre})
      : courant = const Parametres(
          nom: 'Boutique Mama', adresse: 'Rue Joss', tauxTva: 19.25, prefixeFacture: 'FAC', seuilAlerteDefaut: 5,
        );

  Parametres courant;
  final void Function(Parametres)? onEnregistre;
  int enregistrements = 0;

  @override
  Future<Parametres> lire() async => courant;

  final List<String> logos = [];

  @override
  Future<String?> envoyerLogo(Uint8List octets) async {
    logos.add('logo+ ${octets.length}');
    return '/api/v1/entreprise/logo?v=1';
  }

  @override
  Future<void> supprimerLogo() async => logos.add('logo-');

  @override
  Future<Parametres> enregistrer(Parametres p) async {
    enregistrements++;
    courant = p;
    onEnregistre?.call(p);
    return p;
  }
}

Vente uneVente(
  int id, {
  String? numero,
  int total = 13500,
  int paye = 13500,
  StatutVente statut = StatutVente.soldee,
  String? client,
  DateTime? date,
  String? motifAnnulation,
  List<LigneVente>? lignes,
  List<PaiementVente>? paiements,
}) =>
    Vente(
      id: id,
      uuid: 'uuid-$id',
      numero: numero ?? 'FAC-${id.toString().padLeft(5, '0')}',
      date: date ?? DateTime.now(),
      statut: statut,
      sousTotal: total,
      remise: 0,
      total: total,
      tauxTva: 19.25,
      tva: (total * 19.25 / 119.25).round(),
      totalHt: total - (total * 19.25 / 119.25).round(),
      montantPaye: paye,
      resteAPayer: statut == StatutVente.annulee ? 0 : total - paye,
      motifAnnulation: motifAnnulation,
      clientId: client == null ? null : 7,
      clientNom: client,
      vendeur: 'Awa Vendeuse',
      lignes: lignes ??
          [LigneVente(designation: 'Riz 25kg', unite: 'sac', quantite: 1, prixUnitaire: total, remise: 0, total: total)],
      paiements: paiements ?? (paye > 0 ? [PaiementVente(mode: ModePaiement.especes, montant: paye)] : []),
    );

/// Ventes en mémoire. Enregistre ce que l'application envoie, pour le vérifier dans les tests.
class FakeVentesRepository implements VentesRepository {
  FakeVentesRepository({List<Vente>? ventes}) : items = ventes ?? [];

  List<Vente> items;

  /// Clients connus : donne leur nom aux ventes créées (renseigné par `lancerApp`).
  FakeClientsRepository? clients;
  final List<Map<String, Object?>> creations = [];
  final List<String> appels = [];
  ApiException? erreurCreation;
  int _prochain = 100;

  @override
  Future<Vente> creer({
    required String uuid,
    required List<LignePanier> lignes,
    required List<PaiementSaisi> paiements,
    int remise = 0,
    int? clientId,
  }) async {
    creations.add({
      'uuid': uuid,
      'lignes': [for (final l in lignes) (l.produit.id, l.quantite)],
      'remises': [for (final l in lignes) if (l.remise > 0) (l.produit.id, l.remise)],
      'paiements': [for (final p in paiements) (p.mode, p.montant, p.reference)],
      'remise': remise,
      'clientId': clientId,
    });
    if (erreurCreation != null) throw erreurCreation!;

    final sous = lignes.fold<int>(0, (s, l) => s + l.total);
    final total = sous - remise;
    final paye = paiements.fold<int>(0, (s, p) => s + p.montant);
    final client = clients?.items.where((c) => c.id == clientId).firstOrNull;
    final v = uneVente(
      _prochain++,
      numero: 'FAC-${(items.length + 1).toString().padLeft(5, '0')}',
      total: total,
      paye: paye,
      statut: paye >= total ? StatutVente.soldee : (paye == 0 ? StatutVente.impayee : StatutVente.partielle),
      client: client?.nom,
      lignes: [
        for (final l in lignes)
          LigneVente(designation: l.produit.nom, unite: l.produit.unite, quantite: l.quantite, prixUnitaire: l.produit.prixVente, remise: l.remise, total: l.total),
      ],
      paiements: [for (final p in paiements) PaiementVente(mode: p.mode, montant: p.montant, reference: p.reference)],
    );
    items = [v, ...items];
    return v;
  }

  @override
  Future<Resultats<Vente>> ventes({DateTime? du, DateTime? au, String? statut, int page = 1}) async {
    appels.add('ventes statut=${statut ?? '-'} du=${du == null ? '-' : 'oui'}');
    final liste = statut == null ? items : items.where((v) => v.statut.code == statut).toList();
    return Resultats(liste, page: 1, derniere: 1);
  }

  @override
  Future<Vente> vente(int id) async => items.firstWhere((v) => v.id == id);

  @override
  Future<Vente> annuler(int id, String motif) async {
    appels.add('annuler $id $motif');
    final a = items.firstWhere((v) => v.id == id);
    final v = uneVente(a.id, numero: a.numero, total: a.total, paye: a.montantPaye, statut: StatutVente.annulee, motifAnnulation: motif, lignes: a.lignes);
    items = [for (final i in items) i.id == id ? v : i];
    return v;
  }

  @override
  Future<Uint8List> pdf(int id) async {
    appels.add('pdf $id');
    return Uint8List.fromList([0x25, 0x50, 0x44, 0x46]); // « %PDF »
  }

  @override
  Future<Encaissements> encaissements({DateTime? du, DateTime? au}) async {
    final valides = items.where((v) => !v.annulee);
    final parMode = <ModePaiement, int>{};
    for (final v in valides) {
      for (final p in v.paiements) {
        parMode[p.mode] = (parMode[p.mode] ?? 0) + p.montant;
      }
    }
    return Encaissements(total: parMode.values.fold(0, (a, b) => a + b), parMode: parMode);
  }
}

/// Clients, dettes et remboursements en mémoire, avec la règle du serveur : un paiement est réparti
/// sur les dettes de la plus ancienne à la plus récente, et jamais au-delà de ce que le client doit.
class FakeClientsRepository implements ClientsRepository {
  FakeClientsRepository({
    List<Client>? clients,
    Map<int, List<DetteOuverte>>? dettes,
    Map<int, List<Vente>>? achats,
  })  : items = clients ??
            [
              const Client(id: 7, nom: 'Chantier Bonabéri', telephone: '699001122', soldeDette: 22000),
              const Client(id: 8, nom: 'Mme Ngono', telephone: '677334455'),
            ],
        dettes = dettes ??
            {
              7: [
                DetteOuverte(id: 1, venteId: 3, numero: 'FAC-00003', date: DateTime(2026, 11, 6, 10), montantInitial: 52000, resteAPayer: 22000),
              ],
            },
        achats = achats ?? {7: [uneVente(3, total: 52000, paye: 30000, statut: StatutVente.partielle, client: 'Chantier Bonabéri')]};

  List<Client> items;
  Map<int, List<DetteOuverte>> dettes;
  Map<int, List<Vente>> achats;
  final Map<int, List<RemboursementRecu>> remboursements = {};
  final List<String> appels = [];
  final List<Map<String, Object?>> versements = [];
  ApiException? erreurRemboursement;
  int _prochainId = 50;

  Client _maj(int id, Client Function(Client) f) {
    final nouveau = f(items.firstWhere((c) => c.id == id));
    items = [for (final c in items) c.id == id ? nouveau : c];
    return nouveau;
  }

  @override
  Future<Resultats<Client>> clients({String? q, bool debiteurs = false, int page = 1}) async {
    appels.add('clients q=${q ?? ''} debiteurs=$debiteurs');
    var liste = items.where((c) => q == null || q.isEmpty || '${c.nom} ${c.telephone ?? ''}'.toLowerCase().contains(q.toLowerCase())).toList();
    if (debiteurs) {
      liste = liste.where((c) => c.doitDeLArgent).toList()..sort((a, b) => b.soldeDette.compareTo(a.soldeDette));
    }
    return Resultats(liste, page: 1, derniere: 1);
  }

  @override
  Future<Client> creer({required String nom, String? telephone, String? adresse}) async {
    appels.add('client+ $nom $telephone $adresse');
    final c = Client(id: _prochainId++, nom: nom, telephone: telephone, adresse: adresse);
    items = [...items, c];
    return c;
  }

  @override
  Future<Client> modifier(int id, {required String nom, String? telephone, String? adresse}) async {
    appels.add('client~ $id $nom $telephone $adresse');
    return _maj(id, (c) => Client(id: id, nom: nom, telephone: telephone, adresse: adresse, soldeDette: c.soldeDette));
  }

  @override
  Future<FicheClient> fiche(int id) async {
    final c = items.firstWhere((c) => c.id == id);
    final valides = (achats[id] ?? []).where((v) => !v.annulee);
    return FicheClient(
      client: c,
      nombreVentes: valides.length,
      totalAchats: valides.fold(0, (s, v) => s + v.total),
      derniereVente: valides.isEmpty ? null : valides.first.date,
      dettes: dettes[id] ?? [],
      remboursements: remboursements[id] ?? [],
    );
  }

  @override
  Future<Resultats<Vente>> ventes(int clientId, {int page = 1}) async =>
      Resultats(achats[clientId] ?? [], page: 1, derniere: 1);

  @override
  Future<ResultatRemboursement> rembourser({
    required int clientId,
    required String uuid,
    required int montant,
    required ModePaiement mode,
    String? reference,
  }) async {
    versements.add({'client': clientId, 'uuid': uuid, 'montant': montant, 'mode': mode, 'reference': reference});
    appels.add('rembourser $clientId $montant ${mode.code}');
    if (erreurRemboursement != null) throw erreurRemboursement!;

    final c = items.firstWhere((c) => c.id == clientId);
    if (montant > c.soldeDette) {
      throw ApiException('Validation', status: 422, fieldErrors: {'montant': 'Le montant dépasse la dette du client.'});
    }

    var restant = montant;
    final repartition = <RepartitionDette>[];
    final nouvelles = <DetteOuverte>[];
    for (final d in dettes[clientId] ?? const <DetteOuverte>[]) {
      final part = restant < d.resteAPayer ? restant : d.resteAPayer;
      restant -= part;
      final reste = d.resteAPayer - part;
      if (part > 0) repartition.add(RepartitionDette(numero: d.numero, montant: part, resteAPayer: reste, soldee: reste == 0));
      if (reste > 0) {
        nouvelles.add(DetteOuverte(id: d.id, venteId: d.venteId, numero: d.numero, date: d.date, montantInitial: d.montantInitial, resteAPayer: reste));
      }
    }
    dettes[clientId] = nouvelles;
    final maj = _maj(clientId, (c) => Client(id: c.id, nom: c.nom, telephone: c.telephone, adresse: c.adresse, soldeDette: c.soldeDette - montant));
    remboursements[clientId] = [
      RemboursementRecu(operationUuid: uuid, montant: montant, mode: mode, date: DateTime.now(), reference: reference, utilisateur: 'Awa Vendeuse'),
      ...?remboursements[clientId],
    ];

    return ResultatRemboursement(montant: montant, repartition: repartition, soldeClient: maj.soldeDette);
  }

  @override
  Future<ResumeDettes> resume() async {
    final debiteurs = items.where((c) => c.doitDeLArgent);
    return ResumeDettes(
      totalDu: debiteurs.fold(0, (s, c) => s + c.soldeDette),
      nombreDebiteurs: debiteurs.length,
      nombreDettes: dettes.values.fold(0, (s, l) => s + l.length),
    );
  }
}

/// Tableau de bord en mémoire : renvoie le tableau donné, avec la série tronquée à la période demandée.
class FakeDashboardRepository implements DashboardRepository {
  FakeDashboardRepository({TableauDeBord? tableau, this.erreur}) : tableau = tableau ?? unTableau();

  TableauDeBord tableau;
  ApiException? erreur;
  final List<int> appels = [];

  @override
  Future<TableauDeBord> tableauDeBord({int jours = 7}) async {
    appels.add(jours);
    if (erreur != null) throw erreur!;
    return tableau;
  }
}

/// Notifications en mémoire : marquer comme lu met à jour la liste et le compteur.
class FakeNotificationsRepository implements NotificationsRepository {
  FakeNotificationsRepository({List<NotificationItem>? items, this.erreur}) : items = items ?? [];

  List<NotificationItem> items;
  ApiException? erreur;
  final List<String> appels = [];

  int get _nonLues => items.where((n) => !n.lue).length;

  @override
  Future<PageNotifications> liste() async {
    appels.add('liste');
    if (erreur != null) throw erreur!;
    return PageNotifications(List.of(items), nonLues: _nonLues);
  }

  @override
  Future<int> compteur() async {
    appels.add('compteur');
    return _nonLues;
  }

  @override
  Future<int> marquerLue(int id) async {
    appels.add('lue $id');
    items = [for (final n in items) n.id == id ? n.marquee() : n];
    return _nonLues;
  }

  @override
  Future<void> toutesLues() async {
    appels.add('toutes');
    items = [for (final n in items) n.marquee()];
  }
}

/// Rapports en mémoire ; enregistre les périodes demandées et les exports.
class FakeRapportsRepository implements RapportsRepository {
  FakeRapportsRepository({this.erreur});

  ApiException? erreur;
  final List<String> appels = [];

  void _verifie() {
    if (erreur != null) throw erreur!;
  }

  @override
  Future<RapportVentes> ventes(PeriodeRapport p) async {
    appels.add('ventes ${p.code}');
    _verifie();
    return RapportVentes(
      nombreVentes: 3, chiffreAffaires: 67500, tva: 10900, remises: 1000, panierMoyen: 22500, ventesAnnulees: 1,
      parVendeur: [LigneVendeur(vendeur: 'Awa Vendeuse', nombreVentes: 2, chiffreAffaires: 40500), LigneVendeur(vendeur: 'Mama Ngo', nombreVentes: 1, chiffreAffaires: 27000)],
      parProduit: [LigneProduit(designation: 'Riz 25kg', unite: 'sac', quantite: 5, chiffreAffaires: 67500)],
      parJour: [JourRapport(date: DateTime(2026, 11, 3), chiffreAffaires: 27000), JourRapport(date: DateTime(2026, 11, 9), chiffreAffaires: 40500)],
    );
  }

  @override
  Future<RapportStock> stock() async {
    appels.add('stock');
    _verifie();
    return const RapportStock(
      produits: 3, ruptures: 1, bas: 1, valeurAchat: 250000, valeurVente: 310000, margePotentielle: 60000,
      detail: [
        LigneStock(nom: 'Riz 25kg', unite: 'sac', stock: 20, seuil: 5, etat: 'ok', valeurAchat: 220000),
        LigneStock(nom: 'Huile 5L', unite: 'bidon', stock: 3, seuil: 5, etat: 'bas', valeurAchat: 30000),
        LigneStock(nom: 'Jus', unite: 'bouteille', stock: 0, seuil: 12, etat: 'rupture', valeurAchat: 0),
      ],
    );
  }

  @override
  Future<RapportDettes> dettes(PeriodeRapport p) async {
    appels.add('dettes ${p.code}');
    _verifie();
    return const RapportDettes(
      totalDu: 22000,
      clients: [ClientDebiteur(id: 7, nom: 'Chantier Bonabéri', telephone: '699001122', totalDu: 22000, nombreDettes: 1, ancienneteJours: 45)],
      totalEncaisse: 35000, dontRemboursements: 5000, parMode: [('Espèces', 30000), ('MTN MoMo', 5000)],
    );
  }

  @override
  Future<RapportMarges> marges(PeriodeRapport p) async {
    appels.add('marges ${p.code}');
    _verifie();
    return const RapportMarges(
      chiffreAffaires: 100000, cout: 70000, marge: 30000, tauxMarge: 30,
      parProduit: [LigneMarge(designation: 'Riz 25kg', unite: 'sac', quantite: 5, chiffreAffaires: 100000, cout: 70000, marge: 30000, tauxMarge: 30)],
    );
  }

  @override
  Future<RapportCloture> cloture(PeriodeRapport p) async {
    appels.add('cloture ${p.code}');
    _verifie();
    return const RapportCloture(
      totalEncaisse: 35000, dontRemboursements: 5000, especes: 30000,
      parMode: [('Espèces', 30000), ('MTN MoMo', 5000)],
      parVendeur: [EncaissementVendeur(vendeur: 'Awa Vendeuse', modes: {'especes': 30000, 'mtn_momo': 5000}, total: 35000)],
      nombreVentes: 3, chiffreAffaires: 67500, aCredit: 22000, annulees: 1, montantAnnulees: 4000,
    );
  }

  @override
  Future<Uint8List> exporter(TypeRapport type, FormatExport format, PeriodeRapport p) async {
    appels.add('export ${type.code} ${format.code} ${p.code}');
    _verifie();
    return Uint8List.fromList([1, 2, 3]);
  }
}

/// 7 jours : 0, 0, 13 500, 0, 27 000, 0, 40 500 (aujourd'hui, 2 ventes).
TableauDeBord unTableau({bool toutes = true, bool vide = false}) {
  const cas = [0, 0, 13500, 0, 27000, 0, 40500];
  final base = DateTime(2026, 11, 1);
  return TableauDeBord(
    toutesLesVentes: toutes,
    caAujourdhui: vide ? 0 : 40500,
    ventesAujourdhui: vide ? 0 : 2,
    panierMoyen: vide ? 0 : 20250,
    variationJour: vide ? null : 50,
    jours: 7,
    caPeriode: vide ? 0 : 81000,
    variationPeriode: vide ? null : -12.5,
    serie: [for (var i = 0; i < 7; i++) JourVentes(date: base.add(Duration(days: i)), chiffreAffaires: vide ? 0 : cas[i], nombreVentes: 0)],
    topProduits: vide ? const [] : const [
      ProduitVendu(designation: 'Riz 25kg', unite: 'sac', quantite: 6, chiffreAffaires: 81000),
      ProduitVendu(designation: 'Sucre', unite: 'kg', quantite: 10, chiffreAffaires: 8000),
    ],
  );
}

/// API des ventes dont on commande le réseau : coupé (`reseau`), refus du serveur (`refus`) ou panne (`panne`).
/// Toute vente reçue est notée par identifiant : un renvoi du même identifiant ne crée pas de doublon, comme le vrai serveur.
class VentesApiFactice implements VentesRepository {
  bool reseau = true;
  ApiException? refus;
  bool panne = false;
  int tentatives = 0;
  final Map<String, Map<String, Object?>> recues = {};
  final List<String> ordre = [];

  @override
  Future<Vente> creer({
    required String uuid,
    required List<LignePanier> lignes,
    required List<PaiementSaisi> paiements,
    int remise = 0,
    int? clientId,
  }) async {
    tentatives++;
    if (!reseau) throw ApiException('Impossible de joindre le serveur.', reseau: true);
    if (panne) throw ApiException('Erreur serveur', status: 500);
    if (refus != null) throw refus!;
    if (!recues.containsKey(uuid)) {
      ordre.add(uuid);
      recues[uuid] = {'lignes': [for (final l in lignes) (l.produit.id, l.quantite, l.remise)], 'remise': remise, 'clientId': clientId, 'paiements': [for (final p in paiements) (p.mode, p.montant)]};
    }
    final total = lignes.fold<int>(0, (s, l) => s + l.total) - remise;
    return uneVente(recues.length, total: total, paye: paiements.fold(0, (s, p) => s + p.montant));
  }

  @override
  Future<Resultats<Vente>> ventes({DateTime? du, DateTime? au, String? statut, int page = 1}) async {
    if (!reseau) throw ApiException('Impossible de joindre le serveur.', reseau: true);
    return Resultats(const [], page: 1, derniere: 1);
  }

  @override
  Future<Encaissements> encaissements({DateTime? du, DateTime? au}) async {
    if (!reseau) throw ApiException('Impossible de joindre le serveur.', reseau: true);
    return const Encaissements(total: 0);
  }

  @override
  Future<Vente> vente(int id) => throw UnimplementedError();

  @override
  Future<Vente> annuler(int id, String motif) => throw UnimplementedError();

  @override
  Future<Uint8List> pdf(int id) => throw UnimplementedError();
}

/// API des produits : répond avec [FakeStockRepository] tant que le réseau n'est pas coupé.
class StockApiFactice extends ApiStockRepository {
  StockApiFactice(this.depot) : super(Dio());

  final FakeStockRepository depot;
  bool reseau = true;
  int copies = 0;

  void _verifie() {
    if (!reseau) throw ApiException('Impossible de joindre le serveur.', reseau: true);
  }

  @override
  Future<Resultats<Produit>> produits({String? q, String? etat, int? categorieId, bool archives = false, int page = 1}) async {
    _verifie();
    return depot.produits(q: q, etat: etat, categorieId: categorieId, archives: archives, page: page);
  }

  @override
  Future<List<Produit>> catalogueComplet() async {
    _verifie();
    copies++;
    return depot.items.where((p) => p.actif).toList();
  }

  @override
  Future<String?> envoyerPhoto(int produitId, Uint8List octets) async {
    _verifie();
    return depot.envoyerPhoto(produitId, octets);
  }

  @override
  Future<void> supprimerPhoto(int produitId) async {
    _verifie();
    return depot.supprimerPhoto(produitId);
  }

  @override
  Future<Alertes> alertes() async {
    _verifie();
    return depot.alertes();
  }

  @override
  Future<List<Categorie>> categories() async {
    _verifie();
    return depot.categories();
  }
}

/// API des clients : répond avec [FakeClientsRepository] tant que le réseau n'est pas coupé.
class ClientsApiFactice extends ApiClientsRepository {
  ClientsApiFactice(this.depot) : super(Dio());

  final FakeClientsRepository depot;
  bool reseau = true;

  void _verifie() {
    if (!reseau) throw ApiException('Impossible de joindre le serveur.', reseau: true);
  }

  @override
  Future<Resultats<Client>> clients({String? q, bool debiteurs = false, int page = 1}) async {
    _verifie();
    return depot.clients(q: q, debiteurs: debiteurs, page: page);
  }

  @override
  Future<List<Client>> tousLesClients() async {
    _verifie();
    return depot.items;
  }

  @override
  Future<ResumeDettes> resume() async {
    _verifie();
    return depot.resume();
  }
}

/// Lance l'application connectée avec le rôle donné et des dépôts factices.
Future<void> lancerApp(
  WidgetTester tester, {
  required Session session,
  required FakeStockRepository stock,
  FakeEquipeRepository? equipe,
  FakeJournalRepository? journal,
  FakeParametresRepository? parametres,
  FakeAuthRepository? auth,
  double largeur = 600,
  bool connecte = true,
  bool configurerVue = true,
  FakeVentesRepository? ventes,
  FakeClientsRepository? clients,
  FakeDashboardRepository? dashboard,
  FakeRapportsRepository? rapports,
  FakeNotificationsRepository? notifications,
  Future<void> Function(Uint8List, String)? partage,
  Future<void> Function(Uint8List, String, String)? partageFichier,
  Locale langue = const Locale('fr'),
  PreferencesLangue? preferencesLangue,
  StockageLocal? stockageLocal,
  List<Override> surcharges = const [],

  /// `true` : garde les vrais dépôts avec copie locale et file d'attente ; fournir alors les API via [surcharges].
  bool depotsHorsLigne = false,
}) async {
  final depotClients = clients ?? FakeClientsRepository();
  final depotVentes = ventes ?? FakeVentesRepository();
  depotVentes.clients ??= depotClients;

  // Largeur de téléphone (barre de navigation en bas) ; `largeur` permet de tester le rail des grands écrans.
  // `configurerVue: false` laisse l'appelant fixer lui-même la taille (captures d'écran).
  if (configurerVue) {
    tester.view.physicalSize = Size(largeur, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  await tester.pumpWidget(ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository(session)),
      if (!depotsHorsLigne) stockRepositoryProvider.overrideWithValue(stock),
      equipeRepositoryProvider.overrideWithValue(equipe ?? FakeEquipeRepository()),
      journalRepositoryProvider.overrideWithValue(journal ?? FakeJournalRepository(const [])),
      parametresRepositoryProvider.overrideWithValue(parametres ?? FakeParametresRepository()),
      if (!depotsHorsLigne) ventesRepositoryProvider.overrideWithValue(depotVentes),
      if (!depotsHorsLigne) clientsRepositoryProvider.overrideWithValue(depotClients),
      langueInitialeProvider.overrideWithValue(langue),
      preferencesLangueProvider.overrideWithValue(preferencesLangue ?? PreferencesLangueMemoire()),
      dashboardRepositoryProvider.overrideWithValue(dashboard ?? FakeDashboardRepository()),
      rapportsRepositoryProvider.overrideWithValue(rapports ?? FakeRapportsRepository()),
      notificationsRepositoryProvider.overrideWithValue(notifications ?? FakeNotificationsRepository()),
      intervalleNotificationsProvider.overrideWithValue(null),
      intervalleSyncProvider.overrideWithValue(null),
      stockageLocalProvider.overrideWithValue(stockageLocal ?? StockageLocalMemoire()),
      ...surcharges,
      partageFichierProvider.overrideWithValue(partageFichier ?? (octets, nom, mime) async {}),
      partagePdfProvider.overrideWithValue(partage ?? (octets, nom) async {}),
      tokenStorageProvider.overrideWithValue(MemoryTokenStorage(connecte ? 'jeton' : null)),
    ],
    child: const AfriStockApp(),
  ));
  await tester.pumpAndSettle();
}

/// Texte d'un widget `Text` (simple ou `Text.rich`) retrouvé par sa clé.
String texteDeCle(WidgetTester tester, Key cle) {
  final w = tester.widget<Text>(find.byKey(cle));
  return w.data ?? w.textSpan!.toPlainText();
}

/// Va à l'onglet « Plus » de la barre de navigation.
Future<void> versPlus(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Plus')));
  await tester.pumpAndSettle();
}

/// Touche « Se déconnecter » dans l'onglet « Plus » (le bouton est en bas de la liste).
Future<void> toucherDeconnexion(WidgetTester tester) async {
  await tester.scrollUntilVisible(find.byKey(const Key('bouton-deconnexion')), 200);
  await tester.tap(find.byKey(const Key('bouton-deconnexion')));
  await tester.pumpAndSettle();
}

/// Du panier de la caisse à l'écran de récapitulatif : choisit « Mobile Money » (qui n'ouvre pas le paiement
/// tout de suite) pour que les boutons de paiement restent à toucher dans le récapitulatif.
Future<void> allerEncaisser(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('mode-rapide-mobile')));
  await tester.pump();
  await tester.tap(find.byKey(const Key('bouton-voir-panier')));
  await tester.pumpAndSettle();
}

/// Journal d'activité factice : sert les entrées par pages de [parPage], comme l'API.
class FakeJournalRepository implements JournalRepository {
  FakeJournalRepository(this.entrees, {this.parPage = 30});

  final List<EntreeJournal> entrees;
  final int parPage;
  final List<int> pagesDemandees = [];

  @override
  Future<PageJournal> page(int numero) async {
    pagesDemandees.add(numero);
    final derniere = entrees.isEmpty ? 1 : (entrees.length / parPage).ceil();
    final debut = (numero - 1) * parPage;
    final fin = (debut + parPage).clamp(0, entrees.length);
    return PageJournal(entrees.sublist(debut.clamp(0, entrees.length), fin), page: numero, derniere: derniere);
  }
}
