import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/langue.dart';
import '../../core/theme.dart';
import 'ventes_models.dart';

/// Remise sur une ligne du panier : au plus le montant de la ligne.
class DialogueRemiseLigne extends StatefulWidget {
  const DialogueRemiseLigne({super.key, required this.ligne});

  final LignePanier ligne;

  @override
  State<DialogueRemiseLigne> createState() => _DialogueRemiseLigneState();
}

class _DialogueRemiseLigneState extends State<DialogueRemiseLigne> {
  late final _montant = TextEditingController(text: widget.ligne.remise > 0 ? widget.ligne.remise.toString() : '');
  String? _erreur;

  @override
  void dispose() {
    _montant.dispose();
    super.dispose();
  }

  void _appliquer() {
    final v = _montant.text.trim().isEmpty ? 0 : parseMontant(_montant.text);
    if (v == null) {
      setState(() => _erreur = context.t.montantEntierFcfa);
    } else if (v > widget.ligne.brut) {
      setState(() => _erreur = context.t.remiseLigneMax(formatFcfa(widget.ligne.brut)));
    } else {
      Navigator.pop(context, v);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(context.t.remiseLigneTitre(widget.ligne.produit.nom)),
        content: TextField(
          key: const Key('champ-remise-ligne'),
          controller: _montant,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: context.t.remiseLigneChamp,
            suffixText: 'FCFA',
            errorText: _erreur,
            helperText: context.t.remiseLigneMax(formatFcfa(widget.ligne.brut)),
          ),
          onSubmitted: (_) => _appliquer(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t.communAnnuler)),
          FilledButton(
            key: const Key('appliquer-remise-ligne'),
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            onPressed: _appliquer,
            child: Text(context.t.communValider),
          ),
        ],
      );
}

/// Paiement en plusieurs modes : on ajoute des paiements jusqu'à couvrir le total (ou l'acompte, pour un client à crédit).
class PaiementMixteSheet extends StatefulWidget {
  const PaiementMixteSheet({super.key, required this.total, required this.client});

  final int total;
  final Client? client;

  @override
  State<PaiementMixteSheet> createState() => _PaiementMixteSheetState();
}

class _PaiementMixteSheetState extends State<PaiementMixteSheet> {
  final _paiements = <PaiementSaisi>[];
  late final _montant = TextEditingController(text: widget.total.toString());
  final _reference = TextEditingController();
  ModePaiement _mode = ModePaiement.especes;
  String? _erreur;

  @override
  void dispose() {
    _montant.dispose();
    _reference.dispose();
    super.dispose();
  }

  int get _paye => _paiements.fold(0, (s, p) => s + p.montant);

  int get _reste => widget.total - _paye;

  bool get _valide => _paye > 0 && (_reste == 0 || widget.client != null);

  void _ajouter() {
    final v = parseMontant(_montant.text);
    if (v == null || v <= 0) {
      setState(() => _erreur = context.t.remboursementMontantPositif);
      return;
    }
    // Jamais plus que ce qui reste à payer : un paiement qui dépasse est ramené au reste.
    final montant = v > _reste ? _reste : v;
    if (montant <= 0) return;
    setState(() {
      _erreur = null;
      _paiements.add(PaiementSaisi(_mode, montant, reference: _mode.estMobileMoney && _reference.text.trim().isNotEmpty ? _reference.text.trim() : null));
      _reference.clear();
      _montant.text = _reste.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final t = context.t;
    final soldee = _reste == 0;
    final couleur = soldee ? Couleurs.succes : (widget.client == null ? Couleurs.danger : Couleurs.attention);
    final fond = soldee ? Couleurs.succesClair : (widget.client == null ? Couleurs.dangerClair : Couleurs.attentionClair);

    return Padding(
      padding: EdgeInsets.fromLTRB(Espace.xl, 0, Espace.xl, MediaQuery.viewInsetsOf(context).bottom + Espace.xl),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.mixteTitre, style: texte.titleLarge),
            const SizedBox(height: Espace.xs),
            Text(t.encaissementTotalAPayerDe(formatFcfa(widget.total)), style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
            const SizedBox(height: Espace.m),
            for (var i = 0; i < _paiements.length; i++)
              ListTile(
                key: Key('paiement-ajoute-$i'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.check_circle_rounded, color: Couleurs.succes),
                title: Text(_paiements[i].mode.libelle(t)),
                subtitle: _paiements[i].reference == null ? null : Text(_paiements[i].reference!),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(formatFcfa(_paiements[i].montant), style: texte.titleSmall),
                  IconButton(
                    tooltip: t.communRetirer,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(() {
                      _paiements.removeAt(i);
                      _montant.text = _reste.toString();
                    }),
                  ),
                ]),
              ),
            if (!soldee) ...[
              Wrap(spacing: Espace.s, children: [
                for (final m in ModePaiement.values)
                  ChoiceChip(
                    key: Key('mixte-mode-${m.code}'),
                    label: Text(m.libelle(t)),
                    selected: _mode == m,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _mode = m),
                  ),
              ]),
              const SizedBox(height: Espace.m),
              TextField(
                key: const Key('champ-montant-mixte'),
                controller: _montant,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: t.encaissementMontantPaye, suffixText: 'FCFA', errorText: _erreur),
              ),
              if (_mode.estMobileMoney) ...[
                const SizedBox(height: Espace.m),
                TextField(key: const Key('champ-reference-mixte'), controller: _reference, decoration: InputDecoration(labelText: t.encaissementReference)),
              ],
              const SizedBox(height: Espace.m),
              OutlinedButton.icon(
                key: const Key('ajouter-paiement'),
                onPressed: _ajouter,
                icon: const Icon(Icons.add_rounded),
                label: Text(t.mixteAjouter),
              ),
            ],
            const SizedBox(height: Espace.m),
            Container(
              key: const Key('mixte-reste'),
              margin: const EdgeInsets.only(bottom: Espace.s),
              padding: const EdgeInsets.all(Espace.m),
              decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(Rayon.moyen)),
              child: Row(children: [
                Icon(soldee ? Icons.check_rounded : Icons.schedule_rounded, color: couleur, size: 20),
                const SizedBox(width: Espace.s),
                Expanded(
                  child: Text(
                    soldee
                        ? t.mixteSoldee
                        : (widget.client == null ? t.encaissementResteSansClient(formatFcfa(_reste)) : t.encaissementResteAvecClient(formatFcfa(_reste), widget.client!.nom)),
                    style: texte.bodyMedium?.copyWith(color: couleur, fontWeight: FontWeight.w600),
                  ),
                ),
              ]),
            ),
            FilledButton(
              key: const Key('valider-mixte'),
              onPressed: _valide ? () => Navigator.pop(context, List<PaiementSaisi>.of(_paiements)) : null,
              child: Text(_reste > 0 ? t.encaissementValiderPartiel : t.encaissementValiderVente),
            ),
          ],
        ),
      ),
    );
  }
}
