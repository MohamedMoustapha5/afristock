import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../clients/clients_repository.dart';
import '../stock/stock_providers.dart';
import '../stock/stock_repository.dart';
import '../ventes/caisse_page.dart';
import '../ventes/ventes_repository.dart';
import 'catalogue_local.dart';
import 'file_attente.dart';

/// Fréquence des tentatives automatiques de synchronisation ; `null` les désactive (tests).
final intervalleSyncProvider = Provider<Duration?>((ref) => const Duration(seconds: 30));

class EtatSync {
  const EtatSync({this.enCours = false, this.derniere, this.envoyees = 0});

  final bool enCours;

  /// Dernière synchronisation terminée (même sans rien à envoyer).
  final DateTime? derniere;

  /// Nombre d'opérations envoyées lors de la dernière synchronisation.
  final int envoyees;
}

/// Envoie la file d'attente au serveur, dans l'ordre où les opérations ont été faites (VEN-12, NOT-03).
///
/// - **Pas de réseau** : on s'arrête, tout reste en file, on réessaiera.
/// - **Panne serveur (5xx)** : idem.
/// - **Refus du serveur** (stock insuffisant, client supprimé…) : l'opération passe en « conflit » avec la raison ;
///   les suivantes continuent. L'utilisateur choisit de réessayer ou d'abandonner.
/// - **Coupure en plein envoi** : le renvoi porte le même identifiant, le serveur ne crée pas de doublon.
class Synchroniseur extends Notifier<EtatSync> {
  @override
  EtatSync build() => const EtatSync();

  Future<void> synchroniser() async {
    if (state.enCours) return;
    final proprietaire = ref.read(proprietaireProvider);
    if (proprietaire == null) return;

    state = const EtatSync(enCours: true);
    var envoyees = 0;
    var interrompue = false;

    try {
      final file = ref.read(fileAttenteProvider.notifier);
      final api = ref.read(ventesApiProvider);

      for (final operation in file.enAttente) {
        try {
          await api.creer(
            uuid: operation.id,
            lignes: [for (final l in operation.vente.lignes) l.versPanier()],
            paiements: operation.vente.paiements,
            remise: operation.vente.remise,
            clientId: operation.vente.clientId,
          );
          await file.retirer(operation.id);
          envoyees++;
        } on ApiException catch (e) {
          if (e.reseau) {
            ref.read(horsLigneProvider.notifier).state = true;
            interrompue = true;
            break;
          }
          if (e.sessionInvalide || (e.status ?? 0) >= 500) {
            await file.compterTentative(operation.id);
            interrompue = true;
            break;
          }
          await file.marquerConflit(operation.id, e.fieldErrors.isEmpty ? e.message : e.fieldErrors.values.join('\n'));
        }
      }

      // La copie locale n'est rafraîchie que si plus rien n'attend : sinon elle écraserait le stock déjà vendu hors ligne.
      if (!interrompue && file.enAttente.isEmpty && (envoyees > 0 || await _copieAPeuPresVieille())) await rafraichirCatalogue();
    } finally {
      state = EtatSync(derniere: DateTime.now(), envoyees: envoyees);
    }

    if (envoyees > 0) _actualiserEcrans();
  }

  /// Pas de copie, ou copie vieille de plus de 10 minutes.
  Future<bool> _copieAPeuPresVieille() async {
    final date = await ref.read(catalogueLocalProvider).derniereCopie();
    return date == null || DateTime.now().difference(date) > const Duration(minutes: 10);
  }

  /// Copie les produits et les clients du serveur sur l'appareil. Silencieux hors connexion.
  Future<void> rafraichirCatalogue() async {
    final catalogue = ref.read(catalogueLocalProvider);
    if (!catalogue.disponible) return;
    try {
      await catalogue.enregistrerProduits(await ref.read(stockApiProvider).catalogueComplet());
      await catalogue.enregistrerClients(await ref.read(clientsApiProvider).tousLesClients());
      await catalogue.marquerCopie();
    } on ApiException catch (e) {
      if (e.reseau) ref.read(horsLigneProvider.notifier).state = true;
    }
  }

  /// Vérifie si le serveur répond (sert à sortir du mode hors-ligne dès que la connexion revient).
  Future<void> verifierConnexion() async {
    try {
      await ref.read(dioProvider).get('/ping');
    } catch (_) {
      // Le résultat est enregistré par l'intercepteur réseau (`horsLigneProvider`).
    }
  }

  void _actualiserEcrans() {
    ref.invalidate(ventesProvider);
    ref.invalidate(encaissementsJourProvider);
    ref.invalidate(caisseProduitsProvider);
    ref.invalidate(produitsProvider);
    ref.invalidate(alertesProvider);
    ref.invalidate(listeClientsProvider);
    ref.invalidate(resumeDettesProvider);
  }
}

final synchroniseurProvider = NotifierProvider<Synchroniseur, EtatSync>(Synchroniseur.new);
