import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/stockage_local.dart';
import '../stock/models.dart';
import '../ventes/ventes_models.dart';
import 'file_attente.dart';

/// Copie sur l'appareil des produits et des clients de l'entreprise, pour pouvoir vendre sans connexion.
/// Elle est rafraîchie à chaque synchronisation réussie ; hors ligne, le stock affiché est celui de la dernière
/// synchronisation moins ce qui a été vendu depuis sur cet appareil.
class CatalogueLocal {
  CatalogueLocal(this._stockage, this._proprietaire);

  final StockageLocal _stockage;
  final String? _proprietaire;

  String get _cleProduits => 'catalogue_produits:$_proprietaire';

  String get _cleClients => 'catalogue_clients:$_proprietaire';

  bool get disponible => _proprietaire != null;

  Future<void> enregistrerProduits(List<Produit> produits) async {
    if (!disponible) return;
    await _stockage.ecrire(_cleProduits, jsonEncode([for (final p in produits) p.toJson()]));
  }

  /// `null` si aucune synchronisation n'a encore eu lieu sur cet appareil.
  Future<List<Produit>?> produits() async {
    if (!disponible) return null;
    final brut = await _stockage.lire(_cleProduits);
    if (brut == null) return null;
    return [for (final p in jsonDecode(brut) as List) Produit.fromJson(p as Map<String, dynamic>)];
  }

  /// Une vente faite hors ligne baisse le stock local : la vente suivante ne peut pas dépasser ce qui reste.
  Future<void> retirerStock(Map<int, double> quantitesParProduit) async {
    final produits = await this.produits();
    if (produits == null) return;
    await enregistrerProduits([
      for (final p in produits)
        quantitesParProduit.containsKey(p.id)
            ? p.avecStock((p.stockActuel - quantitesParProduit[p.id]!).clamp(0, double.infinity).toDouble())
            : p,
    ]);
  }

  Future<void> enregistrerClients(List<Client> clients) async {
    if (!disponible) return;
    await _stockage.ecrire(_cleClients, jsonEncode([for (final c in clients) c.toJson()]));
  }

  Future<List<Client>?> clients() async {
    if (!disponible) return null;
    final brut = await _stockage.lire(_cleClients);
    if (brut == null) return null;
    return [for (final c in jsonDecode(brut) as List) Client.fromJson(c as Map<String, dynamic>)];
  }

  /// Date de la dernière copie complète du catalogue.
  Future<DateTime?> derniereCopie() async {
    if (!disponible) return null;
    final brut = await _stockage.lire('catalogue_date:$_proprietaire');
    return brut == null ? null : DateTime.tryParse(brut);
  }

  Future<void> marquerCopie() async {
    if (disponible) await _stockage.ecrire('catalogue_date:$_proprietaire', DateTime.now().toIso8601String());
  }
}

final catalogueLocalProvider = Provider<CatalogueLocal>(
  (ref) => CatalogueLocal(ref.watch(stockageLocalProvider), ref.watch(proprietaireProvider)),
);
