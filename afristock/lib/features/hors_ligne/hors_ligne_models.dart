import '../stock/models.dart';
import '../ventes/ventes_models.dart';

/// Ligne d'une vente faite hors ligne : on garde ce qui a été vendu, tel que l'utilisateur l'a vu.
class LigneHorsLigne {
  const LigneHorsLigne({
    required this.produitId,
    required this.nom,
    required this.unite,
    required this.quantite,
    required this.prixVente,
    this.remise = 0,
  });

  final int produitId;
  final String nom;
  final String unite;
  final double quantite;
  final int prixVente;
  final int remise;

  int get total => ((quantite * prixVente).round() - remise).clamp(0, 1 << 40);

  factory LigneHorsLigne.depuis(LignePanier l) => LigneHorsLigne(
        produitId: l.produit.id,
        nom: l.produit.nom,
        unite: l.produit.unite,
        quantite: l.quantite,
        prixVente: l.produit.prixVente,
        remise: l.remise,
      );

  Map<String, dynamic> toJson() =>
      {'produit_id': produitId, 'nom': nom, 'unite': unite, 'quantite': quantite, 'prix_vente': prixVente, 'remise': remise};

  factory LigneHorsLigne.fromJson(Map<String, dynamic> j) => LigneHorsLigne(
        produitId: j['produit_id'] as int,
        nom: j['nom'] as String,
        unite: j['unite'] as String,
        quantite: (j['quantite'] as num).toDouble(),
        prixVente: j['prix_vente'] as int,
        remise: (j['remise'] as int?) ?? 0,
      );

  /// Ligne de panier équivalente, pour renvoyer la vente au serveur (seuls l'identifiant, la quantité et la remise comptent).
  LignePanier versPanier() => LignePanier(
        produit: Produit(
          id: produitId,
          nom: nom,
          unite: unite,
          prixVente: prixVente,
          stockActuel: quantite,
          seuilAlerte: 0,
          etat: EtatStock.ok,
          actif: true,
        ),
        quantite: quantite,
        remise: remise,
      );
}

/// Vente enregistrée sur l'appareil en attendant le retour de la connexion.
class VenteHorsLigne {
  const VenteHorsLigne({
    required this.lignes,
    required this.paiements,
    required this.total,
    this.remise = 0,
    this.clientId,
    this.clientNom,
  });

  final List<LigneHorsLigne> lignes;
  final List<PaiementSaisi> paiements;
  final int total;
  final int remise;
  final int? clientId;
  final String? clientNom;

  int get paye => paiements.fold(0, (s, p) => s + p.montant);

  int get reste => (total - paye).clamp(0, total);

  Map<String, dynamic> toJson() => {
        'lignes': [for (final l in lignes) l.toJson()],
        'paiements': [
          for (final p in paiements) {'mode': p.mode.code, 'montant': p.montant, 'reference': p.reference},
        ],
        'total': total,
        'remise': remise,
        'client_id': clientId,
        'client_nom': clientNom,
      };

  factory VenteHorsLigne.fromJson(Map<String, dynamic> j) => VenteHorsLigne(
        lignes: [for (final l in j['lignes'] as List) LigneHorsLigne.fromJson(l as Map<String, dynamic>)],
        paiements: [
          for (final p in j['paiements'] as List)
            PaiementSaisi(
              ModePaiement.depuisCode((p as Map<String, dynamic>)['mode'] as String),
              p['montant'] as int,
              reference: p['reference'] as String?,
            ),
        ],
        total: j['total'] as int,
        remise: (j['remise'] as int?) ?? 0,
        clientId: j['client_id'] as int?,
        clientNom: j['client_nom'] as String?,
      );
}

enum EtatOperation {
  /// Prête à être envoyée dès que la connexion revient.
  enAttente,

  /// Refusée par le serveur (stock insuffisant, client supprimé…) : l'utilisateur doit décider.
  conflit,
}

/// Une opération à envoyer au serveur. `id` est l'identifiant (uuid) de la vente : le serveur reconnaît un renvoi
/// et ne l'enregistre qu'une fois, même si la première tentative a abouti sans que l'application l'ait su.
class OperationEnAttente {
  const OperationEnAttente({
    required this.id,
    required this.proprietaire,
    required this.creeLe,
    required this.vente,
    this.etat = EtatOperation.enAttente,
    this.erreur,
    this.tentatives = 0,
  });

  final String id;

  /// Compte (entreprise:utilisateur) qui a fait l'opération : personne d'autre ne peut l'envoyer.
  final String proprietaire;
  final DateTime creeLe;
  final VenteHorsLigne vente;
  final EtatOperation etat;
  final String? erreur;
  final int tentatives;

  OperationEnAttente avec({EtatOperation? etat, Object? erreur = _inchange, int? tentatives}) => OperationEnAttente(
        id: id,
        proprietaire: proprietaire,
        creeLe: creeLe,
        vente: vente,
        etat: etat ?? this.etat,
        erreur: identical(erreur, _inchange) ? this.erreur : erreur as String?,
        tentatives: tentatives ?? this.tentatives,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'proprietaire': proprietaire,
        'cree_le': creeLe.toIso8601String(),
        'vente': vente.toJson(),
        'etat': etat.name,
        'erreur': erreur,
        'tentatives': tentatives,
      };

  factory OperationEnAttente.fromJson(Map<String, dynamic> j) => OperationEnAttente(
        id: j['id'] as String,
        proprietaire: j['proprietaire'] as String,
        creeLe: DateTime.parse(j['cree_le'] as String),
        vente: VenteHorsLigne.fromJson(j['vente'] as Map<String, dynamic>),
        etat: EtatOperation.values.firstWhere((e) => e.name == j['etat'], orElse: () => EtatOperation.enAttente),
        erreur: j['erreur'] as String?,
        tentatives: (j['tentatives'] as int?) ?? 0,
      );
}

const Object _inchange = Object();
