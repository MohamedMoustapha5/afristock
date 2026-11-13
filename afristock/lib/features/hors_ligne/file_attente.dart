import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/stockage_local.dart';
import '../auth/auth_controller.dart';
import 'hors_ligne_models.dart';

/// Identifiant du compte connecté (entreprise:utilisateur), `null` si déconnecté.
final proprietaireProvider = Provider<String?>(
  (ref) => ref.watch(authControllerProvider).valueOrNull?.proprietaire,
);

const _cleFile = 'file_attente';

/// File d'attente persistante des opérations faites hors ligne (VEN-12).
/// Elle survit à la fermeture de l'application ; chaque compte ne voit et n'envoie que les siennes.
class FileAttenteNotifier extends Notifier<List<OperationEnAttente>> {
  List<OperationEnAttente> _toutes = const [];

  @override
  List<OperationEnAttente> build() {
    final proprietaire = ref.watch(proprietaireProvider);
    if (proprietaire != null) _charger(proprietaire);
    return const [];
  }

  StockageLocal get _stockage => ref.read(stockageLocalProvider);

  Future<void> _charger(String proprietaire) async {
    final brut = await _stockage.lire(_cleFile);
    _toutes = brut == null
        ? []
        : [for (final o in jsonDecode(brut) as List) OperationEnAttente.fromJson(o as Map<String, dynamic>)];
    state = [for (final o in _toutes) if (o.proprietaire == proprietaire) o];
  }

  Future<void> _enregistrer(List<OperationEnAttente> miennes) async {
    final proprietaire = ref.read(proprietaireProvider);
    _toutes = [
      for (final o in _toutes) if (o.proprietaire != proprietaire) o,
      ...miennes,
    ];
    state = miennes;
    await _stockage.ecrire(_cleFile, jsonEncode([for (final o in _toutes) o.toJson()]));
  }

  Future<void> ajouter(OperationEnAttente operation) => _enregistrer([...state, operation]);

  Future<void> retirer(String id) => _enregistrer([for (final o in state) if (o.id != id) o]);

  /// Le serveur a refusé l'opération : elle reste visible, avec la raison, jusqu'à ce que l'utilisateur décide.
  Future<void> marquerConflit(String id, String message) => _enregistrer([
        for (final o in state) o.id == id ? o.avec(etat: EtatOperation.conflit, erreur: message, tentatives: o.tentatives + 1) : o,
      ]);

  Future<void> compterTentative(String id) => _enregistrer([
        for (final o in state) o.id == id ? o.avec(tentatives: o.tentatives + 1) : o,
      ]);

  /// Remet une opération en conflit dans la file : elle sera renvoyée à la prochaine synchronisation.
  Future<void> reessayer(String id) => _enregistrer([
        for (final o in state) o.id == id ? o.avec(etat: EtatOperation.enAttente, erreur: null) : o,
      ]);

  List<OperationEnAttente> get enAttente => [for (final o in state) if (o.etat == EtatOperation.enAttente) o];

  List<OperationEnAttente> get conflits => [for (final o in state) if (o.etat == EtatOperation.conflit) o];
}

final fileAttenteProvider = NotifierProvider<FileAttenteNotifier, List<OperationEnAttente>>(FileAttenteNotifier.new);
