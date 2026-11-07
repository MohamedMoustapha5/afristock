import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../stock/models.dart';
import 'ventes_models.dart';

/// Le panier de la vente en cours (VEN-01).
class Panier {
  const Panier({this.lignes = const [], this.remise = 0, this.client, required this.uuid});

  final List<LignePanier> lignes;

  /// Remise globale en FCFA.
  final int remise;
  final Client? client;

  /// Identifiant de la vente, généré dès l'ouverture du panier : si l'envoi est répété après une
  /// coupure réseau, le serveur reconnaît la même vente et ne l'enregistre qu'une fois.
  final String uuid;

  int get nombreArticles => lignes.length;

  int get sousTotal => lignes.fold(0, (s, l) => s + l.total);

  /// Total TTC à payer.
  int get total => (sousTotal - remise).clamp(0, sousTotal);

  bool get vide => lignes.isEmpty;

  Panier copie({List<LignePanier>? lignes, int? remise, Object? client = _inchange}) => Panier(
        lignes: lignes ?? this.lignes,
        remise: remise ?? this.remise,
        client: identical(client, _inchange) ? this.client : client as Client?,
        uuid: uuid,
      );
}

const Object _inchange = Object();

class PanierNotifier extends Notifier<Panier> {
  @override
  Panier build() => Panier(uuid: const Uuid().v4());

  /// Ajoute un produit (ou +1 s'il est déjà dans le panier). Le stock disponible borne la quantité.
  void ajouter(Produit p, {double quantite = 1}) {
    final i = state.lignes.indexWhere((l) => l.produit.id == p.id);
    if (i < 0) {
      if (p.stockActuel <= 0) return;
      state = state.copie(lignes: [...state.lignes, LignePanier(produit: p, quantite: quantite.clamp(0.0, p.stockActuel).toDouble())]);
    } else {
      definirQuantite(p.id, state.lignes[i].quantite + quantite);
    }
  }

  /// Fixe la quantité (bornée au stock) ; une quantité ≤ 0 retire la ligne.
  void definirQuantite(int produitId, double quantite) {
    if (quantite <= 0) return retirer(produitId);
    state = state.copie(lignes: [
      for (final l in state.lignes)
        if (l.produit.id == produitId)
          l.avec(
            quantite: quantite > l.produit.stockActuel ? l.produit.stockActuel : quantite,
            // Une remise ne peut pas dépasser le nouveau montant de la ligne.
            remise: l.remise > (quantite * l.produit.prixVente).round() ? 0 : l.remise,
          )
        else
          l,
    ]);
  }

  void retirer(int produitId) {
    state = state.copie(lignes: state.lignes.where((l) => l.produit.id != produitId).toList(), remise: state.remise);
    if (state.remise > state.sousTotal) state = state.copie(remise: 0);
  }

  void remiseLigne(int produitId, int remise) {
    state = state.copie(lignes: [
      for (final l in state.lignes)
        if (l.produit.id == produitId) l.avec(remise: remise.clamp(0, l.brut)) else l,
    ]);
    if (state.remise > state.sousTotal) state = state.copie(remise: 0);
  }

  void remiseGlobale(int remise) => state = state.copie(remise: remise.clamp(0, state.sousTotal));

  void choisirClient(Client? client) => state = state.copie(client: client);

  /// Repart d'un panier vide avec un nouvel identifiant de vente.
  void vider() => state = Panier(uuid: const Uuid().v4());
}

final panierProvider = NotifierProvider<PanierNotifier, Panier>(PanierNotifier.new);
