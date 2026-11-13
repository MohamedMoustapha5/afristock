import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import '../stock/stock_providers.dart';
import 'ventes_models.dart';
import 'ventes_repository.dart';
import '../../core/langue.dart';

/// Partage ou enregistre un PDF (feuille de partage sur téléphone, téléchargement sur navigateur).
/// Remplaçable dans les tests, où aucune plateforme n'est disponible.
final partagePdfProvider = Provider<Future<void> Function(Uint8List octets, String nomFichier)>(
  (ref) => (octets, nom) => Printing.sharePdf(bytes: octets, filename: nom),
);

/// Détail d'une vente, présenté comme un reçu : lignes, totaux, TVA incluse, paiements (VEN-04, VEN-05).
class VenteDetailPage extends ConsumerWidget {
  const VenteDetailPage({super.key, required this.id, this.nouvelle = false});

  final int id;

  /// Arrivée juste après l'encaissement : affiche la confirmation.
  final bool nouvelle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vente = ref.watch(venteProvider(id));
    final session = ref.watch(authControllerProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(vente.valueOrNull?.numero ?? context.t.venteTitreDefaut)),
      body: vente.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EtatErreur(
          message: e is ApiException ? e.message : context.t.communChargementImpossible,
          onRetry: () => ref.invalidate(venteProvider(id)),
        ),
        data: (v) => ContenuCentre(child: _Recu(vente: v, nouvelle: nouvelle, peutAnnuler: session?.peut('ventes.annuler') ?? false)),
      ),
    );
  }
}

class _Recu extends ConsumerStatefulWidget {
  const _Recu({required this.vente, required this.nouvelle, required this.peutAnnuler});

  final Vente vente;
  final bool nouvelle;
  final bool peutAnnuler;

  @override
  ConsumerState<_Recu> createState() => _RecuState();
}

class _RecuState extends ConsumerState<_Recu> {
  bool _pdfEnCours = false;
  String? _erreur;

  Future<void> _partager() async {
    setState(() {
      _pdfEnCours = true;
      _erreur = null;
    });
    try {
      final octets = await ref.read(ventesRepositoryProvider).pdf(widget.vente.id);
      await ref.read(partagePdfProvider)(octets, '${widget.vente.numero}.pdf');
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _pdfEnCours = false);
    }
  }

  Future<void> _annuler() async {
    final motif = await showDialog<String>(context: context, builder: (_) => const _DialogueAnnulation());
    if (motif == null) return;

    try {
      await ref.read(ventesRepositoryProvider).annuler(widget.vente.id, motif);
      ref.invalidate(venteProvider(widget.vente.id));
      ref.invalidate(ventesProvider);
      ref.invalidate(encaissementsJourProvider);
      actualiserStock(ref); // les articles sont revenus en stock
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.fieldErrors.values.firstOrNull ?? e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.vente;
    final texte = Theme.of(context).textTheme;
    final (couleur, _) = switch (v.statut) {
      StatutVente.soldee => (Couleurs.succes, 0),
      StatutVente.partielle => (Couleurs.attention, 0),
      StatutVente.impayee => (Couleurs.danger, 0),
      StatutVente.annulee => (Couleurs.texteDiscret, 0),
    };
    final d = v.date.toLocal();

    return ListView(
      padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, Espace.xxl),
      children: [
        if (widget.nouvelle && !v.annulee)
          Container(
            key: const Key('vente-enregistree'),
            margin: const EdgeInsets.only(bottom: Espace.m),
            padding: const EdgeInsets.all(Espace.m),
            decoration: BoxDecoration(color: Couleurs.succesClair, borderRadius: BorderRadius.circular(Rayon.moyen)),
            child: Row(children: [
              Icon(Icons.check_circle_rounded, color: Couleurs.succes),
              SizedBox(width: Espace.s),
              Expanded(child: Text(context.t.venteEnregistree, style: TextStyle(color: Couleurs.succes, fontWeight: FontWeight.w600))),
            ]),
          ),
        if (v.annulee)
          Container(
            key: const Key('vente-annulee'),
            margin: const EdgeInsets.only(bottom: Espace.m),
            padding: const EdgeInsets.all(Espace.m),
            decoration: BoxDecoration(color: Couleurs.dangerClair, borderRadius: BorderRadius.circular(Rayon.moyen)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.block_rounded, color: Couleurs.danger),
              const SizedBox(width: Espace.s),
              Expanded(
                child: Text(v.motifAnnulation == null ? context.t.venteAnnulee : context.t.venteAnnuleeMotif(v.motifAnnulation!),
                    style: const TextStyle(color: Couleurs.danger, fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Espace.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(v.numero, style: texte.titleLarge)),
                    Pastille(v.statut.libelle(context.t), couleur: couleur),
                  ],
                ),
                const SizedBox(height: Espace.xs),
                Text(
                  '${formatDateHeure(d)} · ${v.clientNom ?? context.t.clientDePassage}${v.vendeur == null ? '' : ' · ${v.vendeur}'}',
                  style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire),
                ),
                const Divider(height: Espace.xl),
                for (final l in v.lignes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Espace.m),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.designation, style: texte.titleSmall),
                              Text('${formatQuantite(l.quantite)} ${libelleUnite(context, l.unite)} × ${formatFcfa(l.prixUnitaire)}${l.remise > 0 ? ' − ${formatFcfa(l.remise)}' : ''}',
                                  style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
                            ],
                          ),
                        ),
                        Text(formatFcfa(l.total), style: texte.titleSmall),
                      ],
                    ),
                  ),
                const Divider(height: Espace.l),
                if (v.remise > 0) ...[
                  _Ligne(context.t.recuSousTotal, formatFcfa(v.sousTotal)),
                  _Ligne(context.t.recuRemise, '− ${formatFcfa(v.remise)}'),
                ],
                _Ligne(context.t.recuTotalHt, formatFcfa(v.totalHt)),
                _Ligne(context.t.recuTva(formatQuantite(v.tauxTva)), formatFcfa(v.tva)),
                const SizedBox(height: Espace.xs),
                _Ligne(context.t.recuTotalTtc, formatFcfa(v.total), fort: true, cle: const Key('recu-total')),
                const SizedBox(height: Espace.s),
                _Ligne(context.t.recuPaye, formatFcfa(v.montantPaye)),
                if (v.resteAPayer > 0)
                  _Ligne(context.t.recuResteAPayer, formatFcfa(v.resteAPayer), couleur: Couleurs.danger, cle: const Key('recu-reste')),
              ],
            ),
          ),
        ),
        if (v.paiements.isNotEmpty) ...[
          const SizedBox(height: Espace.l),
          SectionTitre(context.t.recuPaiements),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < v.paiements.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: Espace.m),
                    decoration: BoxDecoration(border: i == v.paiements.length - 1 ? null : const Border(bottom: BorderSide(color: Couleurs.bordure))),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            v.paiements[i].reference == null ? v.paiements[i].mode.libelle(context.t) : context.t.ventesRefRecu(v.paiements[i].mode.libelle(context.t), v.paiements[i].reference!),
                            style: texte.bodyMedium,
                          ),
                        ),
                        Text(formatFcfa(v.paiements[i].montant), style: texte.titleSmall),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: Espace.l),
        if (_erreur != null)
          Padding(padding: const EdgeInsets.only(bottom: Espace.m), child: Text(_erreur!, style: const TextStyle(color: Couleurs.danger))),
        FilledButton.icon(
          key: const Key('bouton-partager-pdf'),
          onPressed: _pdfEnCours ? null : _partager,
          icon: _pdfEnCours
              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
              : const Icon(Icons.picture_as_pdf_outlined),
          label: Text(v.resteAPayer > 0 || v.annulee ? context.t.recuPartagerFacture : context.t.recuPartagerRecu),
        ),
        if (widget.peutAnnuler && !v.annulee) ...[
          const SizedBox(height: Espace.s),
          Center(
            child: TextButton.icon(
              key: const Key('bouton-annuler-vente'),
              style: TextButton.styleFrom(foregroundColor: Couleurs.danger),
              onPressed: _annuler,
              icon: const Icon(Icons.block_rounded),
              label: Text(context.t.venteAnnulerBouton),
            ),
          ),
        ],
      ],
    );
  }
}

/// Demande le motif d'annulation. Possède son champ de texte (détruit avec le dialogue, animation terminée).
class _DialogueAnnulation extends StatefulWidget {
  const _DialogueAnnulation();

  @override
  State<_DialogueAnnulation> createState() => _DialogueAnnulationState();
}

class _DialogueAnnulationState extends State<_DialogueAnnulation> {
  final _controleur = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(context.t.venteAnnulerTitre),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t.venteAnnulerMessage),
              const SizedBox(height: Espace.m),
              TextFormField(
                key: const Key('champ-motif-annulation'),
                controller: _controleur,
                autofocus: true,
                decoration: InputDecoration(labelText: context.t.ajusterMotif),
                validator: (v) => (v == null || v.trim().length < 3) ? context.t.venteMotifCourt : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t.venteGarder)),
          FilledButton(
            key: const Key('confirmer-annulation'),
            style: FilledButton.styleFrom(minimumSize: const Size(120, 44), backgroundColor: Couleurs.danger),
            onPressed: () {
              if (_formKey.currentState!.validate()) Navigator.pop(context, _controleur.text.trim());
            },
            child: Text(context.t.venteAnnulerBouton),
          ),
        ],
      );
}

class _Ligne extends StatelessWidget {
  const _Ligne(this.libelle, this.valeur, {this.fort = false, this.couleur, this.cle});

  final String libelle;
  final String valeur;
  final bool fort;
  final Color? couleur;
  final Key? cle;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final style = fort ? texte.titleMedium : texte.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(libelle, style: style?.copyWith(color: couleur ?? (fort ? null : Couleurs.texteSecondaire), fontWeight: fort ? FontWeight.w700 : null)),
          Text(valeur, key: cle, style: style?.copyWith(color: couleur, fontWeight: fort ? FontWeight.w700 : FontWeight.w600)),
        ],
      ),
    );
  }
}
