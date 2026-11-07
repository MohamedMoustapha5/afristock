import '../../core/langue.dart';

// Rapports (RAP-01 à RAP-03) : modèles lus depuis l'API.

class LigneVendeur {
  const LigneVendeur({required this.vendeur, required this.nombreVentes, required this.chiffreAffaires});

  final String vendeur;
  final int nombreVentes;
  final int chiffreAffaires;

  factory LigneVendeur.fromJson(Map<String, dynamic> j) => LigneVendeur(
        vendeur: j['vendeur'] as String,
        nombreVentes: j['nombre_ventes'] as int,
        chiffreAffaires: j['chiffre_affaires'] as int,
      );
}

class LigneProduit {
  const LigneProduit({required this.designation, required this.unite, required this.quantite, required this.chiffreAffaires});

  final String designation;
  final String unite;
  final double quantite;
  final int chiffreAffaires;

  factory LigneProduit.fromJson(Map<String, dynamic> j) => LigneProduit(
        designation: j['designation'] as String,
        unite: j['unite'] as String,
        quantite: (j['quantite'] as num).toDouble(),
        chiffreAffaires: j['chiffre_affaires'] as int,
      );
}

class RapportVentes {
  const RapportVentes({
    required this.nombreVentes,
    required this.chiffreAffaires,
    required this.tva,
    required this.remises,
    required this.panierMoyen,
    required this.ventesAnnulees,
    required this.parVendeur,
    required this.parProduit,
  });

  final int nombreVentes;
  final int chiffreAffaires;
  final int tva;
  final int remises;
  final int panierMoyen;
  final int ventesAnnulees;
  final List<LigneVendeur> parVendeur;
  final List<LigneProduit> parProduit;

  factory RapportVentes.fromJson(Map<String, dynamic> j) => RapportVentes(
        nombreVentes: j['nombre_ventes'] as int,
        chiffreAffaires: j['chiffre_affaires'] as int,
        tva: j['tva'] as int,
        remises: j['remises'] as int,
        panierMoyen: j['panier_moyen'] as int,
        ventesAnnulees: j['ventes_annulees'] as int,
        parVendeur: [for (final v in j['par_vendeur'] as List) LigneVendeur.fromJson(v as Map<String, dynamic>)],
        parProduit: [for (final p in j['par_produit'] as List) LigneProduit.fromJson(p as Map<String, dynamic>)],
      );
}

class LigneStock {
  const LigneStock({required this.nom, required this.unite, required this.stock, required this.seuil, required this.etat, required this.valeurAchat});

  final String nom;
  final String unite;
  final double stock;
  final double seuil;

  /// `ok`, `bas` ou `rupture`.
  final String etat;
  final int valeurAchat;

  factory LigneStock.fromJson(Map<String, dynamic> j) => LigneStock(
        nom: j['nom'] as String,
        unite: j['unite'] as String,
        stock: (j['stock'] as num).toDouble(),
        seuil: (j['seuil_alerte'] as num).toDouble(),
        etat: j['etat'] as String,
        valeurAchat: j['valeur_achat'] as int,
      );
}

class RapportStock {
  const RapportStock({
    required this.produits,
    required this.ruptures,
    required this.bas,
    required this.valeurAchat,
    required this.valeurVente,
    required this.margePotentielle,
    required this.detail,
  });

  final int produits;
  final int ruptures;
  final int bas;
  final int valeurAchat;
  final int valeurVente;
  final int margePotentielle;
  final List<LigneStock> detail;

  /// Produits à réapprovisionner : en rupture d'abord, puis stock bas.
  List<LigneStock> get aReapprovisionner =>
      [...detail.where((l) => l.etat == 'rupture'), ...detail.where((l) => l.etat == 'bas')];

  factory RapportStock.fromJson(Map<String, dynamic> j) => RapportStock(
        produits: j['produits'] as int,
        ruptures: j['ruptures'] as int,
        bas: j['bas'] as int,
        valeurAchat: j['valeur_achat'] as int,
        valeurVente: j['valeur_vente'] as int,
        margePotentielle: j['marge_potentielle'] as int,
        detail: [for (final l in j['produits_detail'] as List) LigneStock.fromJson(l as Map<String, dynamic>)],
      );
}

class ClientDebiteur {
  const ClientDebiteur({required this.id, required this.nom, required this.telephone, required this.totalDu, required this.nombreDettes, required this.ancienneteJours});

  final int id;
  final String nom;
  final String? telephone;
  final int totalDu;
  final int nombreDettes;
  final int ancienneteJours;

  factory ClientDebiteur.fromJson(Map<String, dynamic> j) => ClientDebiteur(
        id: j['client_id'] as int,
        nom: j['nom'] as String,
        telephone: j['telephone'] as String?,
        totalDu: j['total_du'] as int,
        nombreDettes: j['nombre_dettes'] as int,
        ancienneteJours: j['anciennete_jours'] as int,
      );
}

class RapportDettes {
  const RapportDettes({
    required this.totalDu,
    required this.clients,
    required this.totalEncaisse,
    required this.dontRemboursements,
    required this.parMode,
  });

  final int totalDu;
  final List<ClientDebiteur> clients;
  final int totalEncaisse;
  final int dontRemboursements;

  /// Libellé du mode (« MTN MoMo ») et montant encaissé sur la période.
  final List<(String, int)> parMode;

  factory RapportDettes.fromJson(Map<String, dynamic> j) {
    final enc = j['encaissements'] as Map<String, dynamic>;
    return RapportDettes(
      totalDu: j['total_du'] as int,
      clients: [for (final c in j['clients'] as List) ClientDebiteur.fromJson(c as Map<String, dynamic>)],
      totalEncaisse: enc['total'] as int,
      dontRemboursements: enc['dont_remboursements'] as int,
      parMode: [for (final m in enc['par_mode'] as List) ((m as Map<String, dynamic>)['libelle'] as String, m['montant'] as int)],
    );
  }
}

/// Un des trois rapports, pour l'export.
enum TypeRapport {
  ventes('ventes'),
  stock('stock'),
  dettes('dettes');

  const TypeRapport(this.code);

  final String code;

  String libelle(AppLocalizations t) => switch (this) {
        ventes => t.navVentes,
        stock => t.produitSectionStock,
        dettes => t.rapportsOngletDettes,
      };
}

enum FormatExport {
  pdf('pdf', 'PDF', 'application/pdf'),
  xlsx('xlsx', 'Excel', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');

  const FormatExport(this.code, this.libelle, this.mime);

  final String code;
  final String libelle;
  final String mime;
}

/// Période d'un rapport : bornes incluses, au jour près. `code` identifie la période
/// (`aujourdhui`, `7j`, `mois`, `perso`) ; le libellé affiché dépend de la langue.
class PeriodeRapport {
  const PeriodeRapport(this.code, this.du, this.au);

  final String code;
  final DateTime du;
  final DateTime au;

  String libelle(AppLocalizations t) => switch (code) {
        'aujourdhui' => t.periodeAujourdhui,
        '7j' => t.rapportsPeriode7j,
        'mois' => t.rapportsPeriodeMois,
        _ => t.rapportsPeriodePerso,
      };

  static PeriodeRapport aujourdhui([DateTime? now]) {
    final n = now ?? DateTime.now();
    final j = DateTime(n.year, n.month, n.day);
    return PeriodeRapport('aujourdhui', j, j);
  }

  static PeriodeRapport septJours([DateTime? now]) {
    final n = now ?? DateTime.now();
    final j = DateTime(n.year, n.month, n.day);
    return PeriodeRapport('7j', j.subtract(const Duration(days: 6)), j);
  }

  static PeriodeRapport ceMois([DateTime? now]) {
    final n = now ?? DateTime.now();
    return PeriodeRapport('mois', DateTime(n.year, n.month, 1), DateTime(n.year, n.month, n.day));
  }
}