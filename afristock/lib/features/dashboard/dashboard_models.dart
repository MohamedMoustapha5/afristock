class JourVentes {
  const JourVentes({required this.date, required this.chiffreAffaires, required this.nombreVentes});

  final DateTime date;
  final int chiffreAffaires;
  final int nombreVentes;

  factory JourVentes.fromJson(Map<String, dynamic> j) => JourVentes(
        date: DateTime.parse(j['date'] as String),
        chiffreAffaires: j['ca'] as int,
        nombreVentes: j['nombre_ventes'] as int,
      );
}

class ProduitVendu {
  const ProduitVendu({required this.designation, required this.unite, required this.quantite, required this.chiffreAffaires});

  final String designation;
  final String unite;
  final double quantite;
  final int chiffreAffaires;

  factory ProduitVendu.fromJson(Map<String, dynamic> j) => ProduitVendu(
        designation: j['designation'] as String,
        unite: j['unite'] as String,
        quantite: (j['quantite'] as num).toDouble(),
        chiffreAffaires: j['chiffre_affaires'] as int,
      );
}

/// Indicateurs du tableau de bord (DAS-01, DAS-02, DAS-04).
class TableauDeBord {
  const TableauDeBord({
    required this.toutesLesVentes,
    required this.caAujourdhui,
    required this.ventesAujourdhui,
    required this.panierMoyen,
    required this.variationJour,
    required this.jours,
    required this.caPeriode,
    required this.variationPeriode,
    required this.serie,
    required this.topProduits,
  });

  /// `true` : toute l'entreprise ; `false` : seulement les ventes de l'utilisateur.
  final bool toutesLesVentes;
  final int caAujourdhui;
  final int ventesAujourdhui;
  final int panierMoyen;

  /// Évolution en % par rapport à hier ; `null` quand il n'y a rien à comparer.
  final double? variationJour;
  final int jours;
  final int caPeriode;
  final double? variationPeriode;
  final List<JourVentes> serie;
  final List<ProduitVendu> topProduits;

  factory TableauDeBord.fromJson(Map<String, dynamic> j) {
    final a = j['aujourdhui'] as Map<String, dynamic>;
    final p = j['periode'] as Map<String, dynamic>;
    return TableauDeBord(
      toutesLesVentes: j['portee'] == 'entreprise',
      caAujourdhui: a['chiffre_affaires'] as int,
      ventesAujourdhui: a['nombre_ventes'] as int,
      panierMoyen: a['panier_moyen'] as int,
      variationJour: (a['variation_pct'] as num?)?.toDouble(),
      jours: p['jours'] as int,
      caPeriode: p['chiffre_affaires'] as int,
      variationPeriode: (p['variation_pct'] as num?)?.toDouble(),
      serie: [for (final s in p['serie'] as List) JourVentes.fromJson(s as Map<String, dynamic>)],
      topProduits: [for (final t in (j['top_produits'] as List)) ProduitVendu.fromJson(t as Map<String, dynamic>)],
    );
  }
}
