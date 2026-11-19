import '../../core/langue.dart';

double _nombre(Object? v) => (v as num).toDouble();

class Categorie {
  const Categorie({required this.id, required this.nom, this.produitsCount = 0});

  final int id;
  final String nom;
  final int produitsCount;

  factory Categorie.fromJson(Map<String, dynamic> j) => Categorie(
        id: j['id'] as int,
        nom: j['nom'] as String,
        produitsCount: (j['produits_count'] as int?) ?? 0,
      );
}

/// État de stock d'un produit, calculé par l'API (STK-07).
enum EtatStock { ok, bas, rupture }

class Produit {
  const Produit({
    required this.id,
    required this.nom,
    required this.unite,
    required this.prixVente,
    required this.stockActuel,
    required this.seuilAlerte,
    required this.etat,
    required this.actif,
    this.reference,
    this.prixAchat,
    this.categorieId,
    this.categorieNom,
    this.photoUrl,
  });

  final int id;
  final String nom;
  final String? reference;
  final String unite;

  /// Absent de la réponse pour les rôles qui ne gèrent pas le stock (ex. vendeur).
  final int? prixAchat;
  final int prixVente;
  final double stockActuel;
  final double seuilAlerte;
  final EtatStock etat;
  final bool actif;
  final int? categorieId;
  final String? categorieNom;

  /// Adresse (relative à l'API) de la photo, avec un numéro de version ; `null` s'il n'y en a pas.
  final String? photoUrl;

  /// Même forme que la réponse de l'API : sert au catalogue gardé sur l'appareil (mode hors-ligne).
  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'reference': reference,
        'unite': unite,
        'prix_achat': prixAchat,
        'prix_vente': prixVente,
        'stock_actuel': stockActuel,
        'seuil_alerte': seuilAlerte,
        'etat': etat.name,
        'actif': actif,
        'categorie': categorieId == null ? null : {'id': categorieId, 'nom': categorieNom},
        'photo_url': photoUrl,
      };

  /// Copie avec un nouveau stock (l'état est recalculé).
  Produit avecStock(double stock) => Produit(
        id: id,
        nom: nom,
        unite: unite,
        prixVente: prixVente,
        stockActuel: stock,
        seuilAlerte: seuilAlerte,
        etat: stock <= 0 ? EtatStock.rupture : (seuilAlerte > 0 && stock <= seuilAlerte ? EtatStock.bas : EtatStock.ok),
        actif: actif,
        reference: reference,
        prixAchat: prixAchat,
        categorieId: categorieId,
        categorieNom: categorieNom,
        photoUrl: photoUrl,
      );

  factory Produit.fromJson(Map<String, dynamic> j) {
    final categorie = j['categorie'] as Map<String, dynamic>?;
    return Produit(
      id: j['id'] as int,
      nom: j['nom'] as String,
      reference: j['reference'] as String?,
      unite: j['unite'] as String,
      prixAchat: j['prix_achat'] as int?,
      prixVente: j['prix_vente'] as int,
      stockActuel: _nombre(j['stock_actuel']),
      seuilAlerte: _nombre(j['seuil_alerte']),
      etat: EtatStock.values.byName(j['etat'] as String),
      actif: j['actif'] as bool,
      categorieId: categorie?['id'] as int?,
      categorieNom: categorie?['nom'] as String?,
      photoUrl: j['photo_url'] as String?,
    );
  }
}

/// Données saisies dans le formulaire produit.
class ProduitDraft {
  const ProduitDraft({
    required this.nom,
    required this.prixVente,
    this.reference,
    this.categorieId,
    this.unite = 'pièce',
    this.prixAchat = 0,
    this.seuilAlerte,
    this.stockInitial = 0,
  });

  final String nom;
  final String? reference;
  final int? categorieId;
  final String unite;
  final int prixAchat;
  final int prixVente;
  final double? seuilAlerte;
  final double stockInitial;
}

enum TypeMouvement {
  entree,
  sortieVente,
  ajustement,
  retour,
  casse;

  String libelle(AppLocalizations t) => switch (this) {
        entree => t.mouvementEntree,
        sortieVente => t.mouvementVente,
        ajustement => t.mouvementAjustement,
        retour => t.mouvementRetour,
        casse => t.ajusterCasse,
      };

  static TypeMouvement depuisApi(String valeur) => switch (valeur) {
        'entree' => entree,
        'sortie_vente' => sortieVente,
        'ajustement' => ajustement,
        'retour' => retour,
        'casse' => casse,
        _ => ajustement,
      };
}

class Mouvement {
  const Mouvement({
    required this.id,
    required this.type,
    required this.quantite,
    required this.stockApres,
    required this.date,
    this.motif,
    this.utilisateur,
    this.produit,
  });

  final int id;
  final TypeMouvement type;

  /// Signée : positive = entrée en stock, négative = sortie.
  final double quantite;
  final double stockApres;
  final String? motif;
  final String? utilisateur;
  final String? produit;
  final DateTime date;

  factory Mouvement.fromJson(Map<String, dynamic> j) => Mouvement(
        id: j['id'] as int,
        type: TypeMouvement.depuisApi(j['type'] as String),
        quantite: _nombre(j['quantite']),
        stockApres: _nombre(j['stock_apres']),
        motif: j['motif'] as String?,
        utilisateur: j['utilisateur'] as String?,
        produit: j['produit'] as String?,
        date: DateTime.parse(j['date'] as String),
      );
}

class Alertes {
  const Alertes({
    this.ruptures = 0,
    this.bas = 0,
    this.produitsEnRupture = const [],
    this.produitsBas = const [],
  });

  final int ruptures;
  final int bas;
  final List<Produit> produitsEnRupture;
  final List<Produit> produitsBas;

  int get total => ruptures + bas;

  factory Alertes.fromJson(Map<String, dynamic> j) => Alertes(
        ruptures: j['ruptures_count'] as int,
        bas: j['bas_count'] as int,
        produitsEnRupture: _produits(j['ruptures']),
        produitsBas: _produits(j['bas']),
      );

  static List<Produit> _produits(Object? v) {
    final liste = v is Map ? v['data'] : v;
    return (liste as List).map((e) => Produit.fromJson(e as Map<String, dynamic>)).toList();
  }
}

/// Une page de résultats paginés (nommée ainsi pour ne pas heurter `Page` de Flutter).
class Resultats<T> {
  const Resultats(this.items, {required this.page, required this.derniere});

  final List<T> items;
  final int page;
  final int derniere;

  bool get aSuite => page < derniere;
}
