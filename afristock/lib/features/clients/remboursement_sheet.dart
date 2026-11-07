import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../auth/widgets/auth_scaffold.dart' show MessageErreur;
import '../ventes/ventes_models.dart';
import 'clients_models.dart';
import 'clients_repository.dart';
import '../../core/langue.dart';

/// Enregistre l'argent qu'un client verse pour réduire ses dettes (CLI-04).
/// Retourne le résultat (répartition sur les dettes, nouveau solde) ou `null` si abandonné.
Future<ResultatRemboursement?> ouvrirRemboursement(BuildContext context, Client client) =>
    showModalBottomSheet<ResultatRemboursement>(
      context: context,
      isScrollControlled: true,
      builder: (_) => RemboursementSheet(client: client),
    );

class RemboursementSheet extends ConsumerStatefulWidget {
  const RemboursementSheet({super.key, required this.client});

  final Client client;

  @override
  ConsumerState<RemboursementSheet> createState() => _RemboursementSheetState();
}

class _RemboursementSheetState extends ConsumerState<RemboursementSheet> {
  late final _montant = TextEditingController(text: widget.client.soldeDette.toString());
  final _reference = TextEditingController();

  /// Identifiant de l'opération : le même pour tous les essais de cette saisie (coupure réseau, nouveau clic),
  /// pour que le serveur n'enregistre qu'un seul remboursement.
  final String _operation = const Uuid().v4();

  ModePaiement _mode = ModePaiement.especes;
  bool _enCours = false;
  String? _erreur;

  @override
  void dispose() {
    _montant.dispose();
    _reference.dispose();
    super.dispose();
  }

  int get _saisi => parseMontant(_montant.text) ?? 0;

  int get _solde => widget.client.soldeDette;

  bool get _valide => _saisi > 0 && _saisi <= _solde;

  String? get _erreurMontant {
    if (_montant.text.trim().isEmpty) return null;
    if (parseMontant(_montant.text) == null) return context.t.remboursementMontantInvalide;
    if (_saisi <= 0) return context.t.remboursementMontantPositif;
    if (_saisi > _solde) return context.t.remboursementPlusQueDette(formatFcfa(_solde));
    return null;
  }

  Future<void> _valider() async {
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    try {
      final resultat = await ref.read(clientsRepositoryProvider).rembourser(
            clientId: widget.client.id,
            uuid: _operation,
            montant: _saisi,
            mode: _mode,
            reference: _reference.text.trim().isEmpty ? null : _reference.text.trim(),
          );
      actualiserClients(ref, clientId: widget.client.id);
      if (mounted) Navigator.pop(context, resultat);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.fieldErrors.isEmpty ? e.message : e.fieldErrors.values.join('\n'));
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final apres = _valide ? _solde - _saisi : null;

    return Padding(
      padding: EdgeInsets.fromLTRB(Espace.xl, 0, Espace.xl, MediaQuery.viewInsetsOf(context).bottom + Espace.xl),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.t.remboursementTitre, style: texte.titleLarge),
            const SizedBox(height: Espace.xs),
            Text(context.t.remboursementClientDoit(widget.client.nom, formatFcfa(_solde)), style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
            const SizedBox(height: Espace.l),
            TextField(
              key: const Key('champ-montant-remboursement'),
              controller: _montant,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: context.t.encaissementMontantRecu,
                suffixText: 'FCFA',
                errorText: _erreurMontant,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Espace.s),
            Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                key: const Key('tout-solder'),
                avatar: const Icon(Icons.done_all_rounded, size: 18),
                label: Text(context.t.remboursementToutSolder),
                onPressed: () => setState(() => _montant.text = _solde.toString()),
              ),
            ),
            const SizedBox(height: Espace.m),
            Text(context.t.remboursementModePaiement, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
            const SizedBox(height: Espace.xs),
            Wrap(
              spacing: Espace.s,
              children: [
                for (final m in ModePaiement.values)
                  ChoiceChip(
                    key: Key('mode-${m.code}'),
                    label: Text(m.libelle(context.t)),
                    selected: _mode == m,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _mode = m),
                  ),
              ],
            ),
            if (_mode.estMobileMoney) ...[
              const SizedBox(height: Espace.m),
              TextField(
                key: const Key('champ-reference-remboursement'),
                controller: _reference,
                decoration: InputDecoration(labelText: context.t.encaissementReference),
              ),
            ],
            const SizedBox(height: Espace.m),
            if (apres != null)
              Container(
                key: const Key('reste-apres'),
                margin: const EdgeInsets.only(bottom: Espace.m),
                padding: const EdgeInsets.all(Espace.m),
                decoration: BoxDecoration(
                  color: apres == 0 ? Couleurs.succesClair : Couleurs.attentionClair,
                  borderRadius: BorderRadius.circular(Rayon.moyen),
                ),
                child: Text(
                  apres == 0 ? context.t.remboursementSoldeTout : context.t.remboursementIlRestera(formatFcfa(apres)),
                  style: texte.bodyMedium?.copyWith(color: apres == 0 ? Couleurs.succes : Couleurs.attention, fontWeight: FontWeight.w600),
                ),
              ),
            if (_erreur != null) MessageErreur(_erreur!),
            FilledButton(
              key: const Key('valider-remboursement'),
              onPressed: _valide && !_enCours ? _valider : null,
              child: _enCours
                  ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Text(context.t.remboursementEnregistrer),
            ),
          ],
        ),
      ),
    );
  }
}
