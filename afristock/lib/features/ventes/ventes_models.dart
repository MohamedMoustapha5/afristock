import '../../core/langue.dart';
import '../stock/models.dart';

/// Modes de paiement enregistrés (VEN-02). Mobile Money : seul le mode est noté en V1, pas d'appel à l'opérateur.
enum ModePaiement {
  especes('especes'),
  mtnMomo('mtn_momo'),
  orangeMoney('orange_money');

  const ModePaiement(this.code);

  final String code;

  String libelle(AppLocalizations t) => switch (this) {
        especes => t.modeEspeces,
        mtnMomo => 'MTN MoMo',
        orangeMoney => 'Orange Money',
      };

  bool get estMobileMoney => this != especes;

  static ModePaiement depuisCode(String code) =>
      ModePaiement.values.firstWhere((m) => m.code == code, orElse: () => especes);
}

enum StatutVente {
  impayee('impayee'),
  partielle('partiellement_payee'),
  soldee('soldee'),
  annulee('annulee');

  const StatutVente(this.code);

  final String code;

  String libelle(AppLocalizations t) => switch (this) {
        impayee => t.statutImpayee,
        partielle => t.statutPartielle,
        soldee => t.statutPayee,
        annulee => t.statutAnnulee,
      };

  static StatutVente depuisCode(String code) =>
      StatutVente.values.firstWhere((s) => s.code == code, orElse: () => soldee);
}

class LigneVente {
  const LigneVente({
    required this.designation,
    required this.unite,
    required this.quantite,
    required this.prixUnitaire,
    required this.remise,
    required this.total,
  });

  final String designation;
  final String unite;
  final double quantite;
  final int prixUnitaire;
  final int remise;
  final int total;

  factory LigneVente.fromJson(Map<String, dynamic> j) => LigneVente(
        designation: j['designation'] as String,
        unite: j['unite'] as String,
        quantite: (j['quantite'] as num).toDouble(),
        prixUnitaire: j['prix_unitaire'] as int,
        remise: j['remise'] as int,
        total: j['total'] as int,
      );
}

class PaiementVente {
  const PaiementVente({required this.mode, required this.montant, this.reference});

  final ModePaiement mode;
  final int montant;
  final String? reference;

  factory PaiementVente.fromJson(Map<String, dynamic> j) => PaiementVente(
        mode: ModePaiement.depuisCode(j['mode'] as String),
        montant: j['montant'] as int,
        reference: j['reference'] as String?,
      );
}

class Vente {
  const Vente({
    required this.id,
    required this.uuid,
    required this.numero,
    required this.date,
    required this.statut,
    required this.sousTotal,
    required this.remise,
    required this.total,
    required this.tauxTva,
    required this.tva,
    required this.totalHt,
    required this.montantPaye,
    required this.resteAPayer,
    this.motifAnnulation,
    this.dateEcheance,
    this.clientId,
    this.clientNom,
    this.vendeur,
    this.lignes = const [],
    this.paiements = const [],
  });

  final int id;
  final String uuid;
  final String numero;
  final DateTime date;
  final StatutVente statut;
  final int sousTotal;
  final int remise;
  final int total;
  final double tauxTva;
  final int tva;
  final int totalHt;
  final int montantPaye;
  final int resteAPayer;
  final String? motifAnnulation;

  /// Échéance de la dette (reste à payer), si le serveur la renseigne.
  final DateTime? dateEcheance;
  final int? clientId;
  final String? clientNom;
  final String? vendeur;
  final List<LigneVente> lignes;
  final List<PaiementVente> paiements;

  bool get annulee => statut == StatutVente.annulee;

  /// Vente faite hors ligne, pas encore envoyée au serveur (pas de numéro de facture ni d'identifiant serveur).
  bool get enAttente => id <= 0;

  factory Vente.fromJson(Map<String, dynamic> j) {
    final client = j['client'] as Map<String, dynamic>?;
    return Vente(
      id: j['id'] as int,
      uuid: j['uuid'] as String,
      numero: j['numero'] as String,
      date: DateTime.parse(j['date'] as String),
      statut: StatutVente.depuisCode(j['statut'] as String),
      sousTotal: j['sous_total'] as int,
      remise: j['remise'] as int,
      total: j['total'] as int,
      tauxTva: (j['taux_tva'] as num).toDouble(),
      tva: j['tva'] as int,
      totalHt: j['total_ht'] as int,
      montantPaye: j['montant_paye'] as int,
      resteAPayer: j['reste_a_payer'] as int,
      motifAnnulation: j['motif_annulation'] as String?,
      dateEcheance: j['date_echeance'] == null ? null : DateTime.tryParse(j['date_echeance'] as String),
      clientId: client?['id'] as int?,
      clientNom: client?['nom'] as String?,
      vendeur: j['vendeur'] as String?,
      lignes: [for (final l in (j['lignes'] as List? ?? const [])) LigneVente.fromJson(l as Map<String, dynamic>)],
      paiements: [for (final p in (j['paiements'] as List? ?? const [])) PaiementVente.fromJson(p as Map<String, dynamic>)],
    );
  }
}

class Client {
  const Client({required this.id, required this.nom, this.telephone, this.adresse, this.soldeDette = 0, this.derniereVente, this.statutDette});

  final int id;
  final String nom;
  final String? telephone;
  final String? adresse;

  /// FCFA que le client doit encore (somme des restes à payer de ses dettes ouvertes).
  final int soldeDette;

  /// Date du dernier achat et état de la dette (« en_retard », « echeance_proche », « en_cours », « a_jour ») : listes seulement.
  final DateTime? derniereVente;
  final String? statutDette;

  bool get doitDeLArgent => soldeDette > 0;

  Map<String, dynamic> toJson() => {'id': id, 'nom': nom, 'telephone': telephone, 'adresse': adresse, 'solde_dette': soldeDette, 'derniere_vente': derniereVente?.toIso8601String(), 'statut_dette': statutDette};

  factory Client.fromJson(Map<String, dynamic> j) => Client(
        id: j['id'] as int,
        nom: j['nom'] as String,
        telephone: j['telephone'] as String?,
        adresse: j['adresse'] as String?,
        soldeDette: (j['solde_dette'] as int?) ?? 0,
        derniereVente: j['derniere_vente'] == null ? null : DateTime.tryParse(j['derniere_vente'] as String),
        statutDette: j['statut_dette'] as String?,
      );
}

class Encaissements {
  const Encaissements({required this.total, this.parMode = const {}, this.parVendeur = const {}});

  final int total;
  final Map<ModePaiement, int> parMode;
  final Map<String, int> parVendeur;

  factory Encaissements.fromJson(Map<String, dynamic> j) => Encaissements(
        total: j['total'] as int,
        parMode: {
          for (final m in (j['par_mode'] as List)) ModePaiement.depuisCode(m['mode'] as String): m['montant'] as int,
        },
        parVendeur: {for (final v in (j['par_vendeur'] as List)) v['vendeur'] as String: v['montant'] as int},
      );
}

/// Ligne du panier avant validation : un produit, une quantité, une remise éventuelle.
class LignePanier {
  const LignePanier({required this.produit, required this.quantite, this.remise = 0});

  final Produit produit;
  final double quantite;
  final int remise;

  int get brut => (quantite * produit.prixVente).round();

  int get total => (brut - remise).clamp(0, brut);

  LignePanier avec({double? quantite, int? remise}) =>
      LignePanier(produit: produit, quantite: quantite ?? this.quantite, remise: remise ?? this.remise);
}

/// Un paiement saisi à l'encaissement.
class PaiementSaisi {
  const PaiementSaisi(this.mode, this.montant, {this.reference});

  final ModePaiement mode;
  final int montant;
  final String? reference;
}
