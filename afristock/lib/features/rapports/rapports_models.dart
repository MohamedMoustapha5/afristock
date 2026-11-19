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
    this.parJour = const [],
  });

  final int nombreVentes;
  final int chiffreAffaires;
  final int tva;
  final int remises;
  final int panierMoyen;
  final int ventesAnnulees;
  final List<LigneVendeur> parVendeur;
  final List<LigneProduit> parProduit;

  /// Chiffre d'affaires de chaque jour de la période (pour le graphique).
  final List<JourRapport> parJour;

  factory RapportVentes.fromJson(Map<String, dynamic> j) => RapportVentes(
        nombreVentes: j['nombre_ventes'] as int,
        chiffreAffaires: j['chiffre_affaires'] as int,
        tva: j['tva'] as int,
        remises: j['remises'] as int,
        panierMoyen: j['panier_moyen'] as int,
        ventesAnnulees: j['ventes_annulees'] as int,
        parVendeur: [for (final v in j['par_vendeur'] as List) LigneVendeur.fromJson(v as Map<String, dynamic>)],
        parProduit: [for (final p in j['par_produit'] as List) LigneProduit.fromJson(p as Map<String, dynamic>)],
        parJour: [for (final p in (j['par_jour'] as List? ?? const [])) JourRapport.fromJson(p as Map<String, dynamic>)],
      );
}

class JourRapport {
  const JourRapport({required this.date, required this.chiffreAffaires});

  final DateTime date;
  final int chiffreAffaires;

  factory JourRapport.fromJson(Map<String, dynamic> j) =>
      JourRapport(date: DateTime.parse(j['date'] as String), chiffreAffaires: j['chiffre_affaires'] as int);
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

/// RAP-05 : marge d'un produit sur la période.
class LigneMarge {
  const LigneMarge({required this.designation, required this.unite, required this.quantite, required this.chiffreAffaires, required this.cout, required this.marge, this.tauxMarge});

  final String designation;
  final String unite;
  final double quantite;
  final int chiffreAffaires;
  final int cout;
  final int marge;
  final double? tauxMarge;

  factory LigneMarge.fromJson(Map<String, dynamic> j) => LigneMarge(
        designation: j['designation'] as String,
        unite: j['unite'] as String,
        quantite: (j['quantite'] as num).toDouble(),
        chiffreAffaires: j['chiffre_affaires'] as int,
        cout: j['cout'] as int,
        marge: j['marge'] as int,
        tauxMarge: (j['taux_marge'] as num?)?.toDouble(),
      );
}

class RapportMarges {
  const RapportMarges({required this.chiffreAffaires, required this.cout, required this.marge, this.tauxMarge, this.parProduit = const []});

  final int chiffreAffaires;
  final int cout;
  final int marge;
  final double? tauxMarge;
  final List<LigneMarge> parProduit;

  factory RapportMarges.fromJson(Map<String, dynamic> j) => RapportMarges(
        chiffreAffaires: j['chiffre_affaires'] as int,
        cout: j['cout'] as int,
        marge: j['marge'] as int,
        tauxMarge: (j['taux_marge'] as num?)?.toDouble(),
        parProduit: [for (final p in j['par_produit'] as List) LigneMarge.fromJson(p as Map<String, dynamic>)],
      );
}

/// Encaissements d'un vendeur, ventilés par mode (code du mode → montant).
class EncaissementVendeur {
  const EncaissementVendeur({required this.vendeur, required this.modes, required this.total});

  final String vendeur;
  final Map<String, int> modes;
  final int total;

  factory EncaissementVendeur.fromJson(Map<String, dynamic> j) => EncaissementVendeur(
        vendeur: j['vendeur'] as String,
        modes: {for (final e in (j['modes'] as Map<String, dynamic>).entries) e.key: (e.value as num).toInt()},
        total: j['total'] as int,
      );
}

/// RAP-06 : clôture de caisse de la période.
class RapportCloture {
  const RapportCloture({
    required this.totalEncaisse,
    required this.dontRemboursements,
    required this.especes,
    required this.parMode,
    required this.parVendeur,
    required this.nombreVentes,
    required this.chiffreAffaires,
    required this.aCredit,
    required this.annulees,
    required this.montantAnnulees,
  });

  final int totalEncaisse;
  final int dontRemboursements;

  /// Espèces qui devraient se trouver dans la caisse.
  final int especes;
  final List<(String, int)> parMode;
  final List<EncaissementVendeur> parVendeur;
  final int nombreVentes;
  final int chiffreAffaires;
  final int aCredit;
  final int annulees;
  final int montantAnnulees;

  factory RapportCloture.fromJson(Map<String, dynamic> j) {
    final ann = j['ventes_annulees'] as Map<String, dynamic>;
    return RapportCloture(
      totalEncaisse: j['total_encaisse'] as int,
      dontRemboursements: j['dont_remboursements'] as int,
      especes: j['especes'] as int,
      parMode: [for (final m in j['par_mode'] as List) ((m as Map<String, dynamic>)['libelle'] as String, m['montant'] as int)],
      parVendeur: [for (final v in j['par_vendeur_mode'] as List) EncaissementVendeur.fromJson(v as Map<String, dynamic>)],
      nombreVentes: j['nombre_ventes'] as int,
      chiffreAffaires: j['chiffre_affaires'] as int,
      aCredit: j['a_credit'] as int,
      annulees: ann['nombre'] as int,
      montantAnnulees: ann['montant'] as int,
    );
  }
}
/// Un des rapports, pour l'écran et l'export.
enum TypeRapport {
  ventes('ventes'),
  stock('stock'),
  dettes('dettes'),
  marges('marges'),
  cloture('cloture');

  const TypeRapport(this.code);

  final String code;

  String libelle(AppLocalizations t) => switch (this) {
        ventes => t.navVentes,
        stock => t.produitSectionStock,
        dettes => t.rapportsOngletDettes,
        marges => t.rapportsOngletMarges,
        cloture => t.rapportsOngletCaisse,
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