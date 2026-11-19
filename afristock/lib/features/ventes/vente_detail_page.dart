import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import '../clients/clients_repository.dart';
import '../clients/remboursement_sheet.dart';
import '../stock/stock_providers.dart';
import 'ventes_models.dart';
import 'ventes_repository.dart';
import '../../core/langue.dart';

/// Partage ou enregistre un PDF (feuille de partage sur téléphone, téléchargement sur navigateur).
/// Remplaçable dans les tests, où aucune plateforme n'est disponible.
final partagePdfProvider = Provider<Future<void> Function(Uint8List octets, String nomFichier)>(
  (ref) => (octets, nom) => Printing.sharePdf(bytes: octets, filename: nom),
);

/// Impression du PDF (boîte de dialogue d'impression du système). Remplaçable dans les tests.
final impressionPdfProvider = Provider<Future<void> Function(Uint8List octets, String nomFichier)>(
  (ref) => (octets, nom) => Printing.layoutPdf(onLayout: (_) async => octets, name: nom),
);

/// Détail d'une vente (maquette « Détail d'une vente ») ou, juste après l'encaissement, la facture
/// « Vente enregistrée » (VEN-04, VEN-05).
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
      body: SafeArea(
        child: vente.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EtatErreur(
            message: e is ApiException ? e.message : context.t.communChargementImpossible,
            onRetry: () => ref.invalidate(venteProvider(id)),
          ),
          data: (v) => ContenuCentre(
            child: _Recu(
              vente: v,
              nouvelle: nouvelle,
              peutAnnuler: session?.peut('ventes.annuler') ?? false,
              peutEncaisser: session?.peut('dettes.gerer') ?? false,
              entreprise: session?.entrepriseNom ?? '',
            ),
          ),
        ),
      ),
    );
  }
}

class _Recu extends ConsumerStatefulWidget {
  const _Recu({required this.vente, required this.nouvelle, required this.peutAnnuler, required this.peutEncaisser, required this.entreprise});

  final Vente vente;
  final bool nouvelle;
  final bool peutAnnuler;
  final bool peutEncaisser;
  final String entreprise;

  @override
  ConsumerState<_Recu> createState() => _RecuState();
}

class _RecuState extends ConsumerState<_Recu> {
  bool _pdfEnCours = false;
  String? _erreur;

  Future<void> _pdf(Future<void> Function(Uint8List, String) action) async {
    setState(() {
      _pdfEnCours = true;
      _erreur = null;
    });
    try {
      final octets = await ref.read(ventesRepositoryProvider).pdf(widget.vente.id);
      await action(octets, '${widget.vente.numero}.pdf');
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _pdfEnCours = false);
    }
  }

  Future<void> _partager() => _pdf(ref.read(partagePdfProvider));

  Future<void> _imprimer() => _pdf(ref.read(impressionPdfProvider));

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

  /// « Encaisser le reste » : remboursement de la dette du client de cette vente.
  Future<void> _encaisserReste() async {
    final v = widget.vente;
    if (v.clientId == null) return;
    final client = Client(id: v.clientId!, nom: v.clientNom ?? '', soldeDette: v.resteAPayer);
    final r = await ouvrirRemboursement(context, client);
    if (r == null || !mounted) return;
    ref.invalidate(venteProvider(v.id));
    ref.invalidate(ventesProvider);
    actualiserClients(ref, clientId: v.clientId);
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.vente;
    final texte = Theme.of(context).textTheme;
    final (libelleStatut, couleur, fond) = switch (v.statut) {
      StatutVente.soldee => (v.statut.libelle(context.t), Couleurs.succes, Couleurs.succesClair),
      StatutVente.partielle => (v.statut.libelle(context.t), Couleurs.attention, Couleurs.attentionClair),
      StatutVente.impayee => (v.statut.libelle(context.t), Couleurs.danger, Couleurs.dangerClair),
      StatutVente.annulee => (v.statut.libelle(context.t), Couleurs.texteSecondaire, const Color(0xFFEDF1F7)),
    };
    final d = v.date.toLocal();
    final jour = formatDateHeure(d).split(' ').first;
    final heure = formatDateHeure(d).split(' ').last;
    final grise = texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire);
    final nouvelle = widget.nouvelle && !v.annulee;

    Widget infoLigne(String libelle, String valeur) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(libelle, style: grise),
            Flexible(child: Text(valeur, textAlign: TextAlign.end, style: texte.bodyMedium)),
          ]),
        );

    final modes = v.paiements.map((p) => p.mode.libelle(context.t)).toSet().join(' + ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(Espace.l, Espace.s, Espace.l, Espace.xxl),
      children: [
        Row(children: [
          TextButton(
            key: Key(nouvelle ? 'recu-fermer' : 'recu-retour'),
            onPressed: () => nouvelle ? context.go('/') : Navigator.of(context).maybePop(),
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 40), foregroundColor: Couleurs.bleu),
            child: Text(nouvelle ? context.t.communFermer : context.t.communRetour),
          ),
          const Spacer(),
          Pastille(libelleStatut, couleur: couleur, fond: fond),
        ]),
        const SizedBox(height: Espace.m),
        if (nouvelle) ...[
          Center(
            child: Container(
              key: const Key('vente-enregistree'),
              width: 70,
              height: 70,
              decoration: const BoxDecoration(color: Couleurs.succesClair, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: Couleurs.succes, size: 34),
            ),
          ),
          const SizedBox(height: Espace.m),
          Text(context.t.venteEnregistree, textAlign: TextAlign.center, style: texte.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: Couleurs.nuit)),
          Text(context.t.recuFactureDate(v.numero, jour), textAlign: TextAlign.center, style: grise),
          const SizedBox(height: Espace.l),
        ] else ...[
          Text(v.numero, style: texte.headlineSmall?.copyWith(fontSize: 24, color: Couleurs.nuit)),
          Text(context.t.recuDateHeure(jour, heure), style: grise),
          const SizedBox(height: Espace.m),
        ],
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
        if (!nouvelle)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: Espace.s),
              child: Column(children: [
                infoLigne(context.t.encaissementClient, v.clientNom ?? context.t.clientDePassage),
                if (v.vendeur != null) infoLigne(context.t.recuVendeur, v.vendeur!),
                infoLigne(context.t.recuModePaiement, modes.isEmpty ? context.t.caisseCredit : modes),
              ]),
            ),
          ),
        if (!nouvelle) const SizedBox(height: Espace.m),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Espace.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nouvelle ? widget.entreprise : context.t.encaissementArticles, style: texte.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                if (nouvelle) const Divider(height: Espace.l),
                if (!nouvelle) const SizedBox(height: Espace.s),
                for (final l in v.lignes)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text.rich(TextSpan(children: [
                            TextSpan(text: l.designation),
                            TextSpan(text: ' × ${formatQuantite(l.quantite)}', style: grise),
                            if (l.remise > 0) TextSpan(text: '  − ${formatFcfa(l.remise)}', style: const TextStyle(color: Couleurs.succes, fontSize: 12.5)),
                          ])),
                        ),
                        Text(formatNombre(l.total), style: texte.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                const Divider(height: Espace.l),
                if (nouvelle || v.remise > 0) _Ligne(context.t.recuSousTotal, formatNombre(v.sousTotal)),
                if (v.remise > 0) _Ligne(context.t.recuRemise, '− ${formatNombre(v.remise)}'),
                if (!nouvelle) _Ligne(context.t.recuTvaIncluseLigne(formatQuantite(v.tauxTva)), formatNombre(v.tva)),
                const SizedBox(height: Espace.xs),
                _Ligne(
                  context.t.caisseTotal,
                  nouvelle ? '${formatNombre(v.total)} FCFA' : '${formatNombre(v.total)} F',
                  fort: true,
                  cle: const Key('recu-total'),
                ),
                if (nouvelle && modes.isNotEmpty) ...[
                  const SizedBox(height: Espace.s),
                  Text(context.t.recuPaiementLigne(modes.toLowerCase()), style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
                ],
              ],
            ),
          ),
        ),
        if (v.resteAPayer > 0 && !v.annulee) ...[
          const SizedBox(height: Espace.m),
          Container(
            padding: const EdgeInsets.all(Espace.l),
            decoration: BoxDecoration(color: Couleurs.attentionClair, borderRadius: BorderRadius.circular(Rayon.grand)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _LigneJaune(context.t.recuPaye, '${formatNombre(v.montantPaye)} F'),
              _LigneJaune(context.t.recuResteAPayer, '${formatNombre(v.resteAPayer)} F', gros: true, cle: const Key('recu-reste')),
              if (v.dateEcheance != null)
                Text(context.t.recuEcheance(formatDateHeure(v.dateEcheance!).split(' ').first), style: const TextStyle(color: Couleurs.attention, fontSize: 12.5)),
            ]),
          ),
        ],
        if (!nouvelle && v.paiements.isNotEmpty) ...[
          const SizedBox(height: Espace.m),
          Card(
            key: const Key('recu-paiements'),
            child: Padding(
              padding: const EdgeInsets.all(Espace.l),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.t.recuPaiements, style: texte.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: Espace.xs),
                for (final p in v.paiements)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Flexible(child: Text(p.reference == null ? p.mode.libelle(context.t) : context.t.ventesRefRecu(p.mode.libelle(context.t), p.reference!), style: grise)),
                      Text('${formatNombre(p.montant)} F', style: texte.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    ]),
                  ),
              ]),
            ),
          ),
        ],
        const SizedBox(height: Espace.l),
        if (_erreur != null)
          Padding(padding: const EdgeInsets.only(bottom: Espace.m), child: Text(_erreur!, style: const TextStyle(color: Couleurs.danger))),
        if (nouvelle) ...[
          FilledButton(
            key: const Key('bouton-partager-pdf'),
            onPressed: _pdfEnCours ? null : _partager,
            child: _pdfEnCours ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : Text(context.t.recuPartagerWhatsapp),
          ),
          const SizedBox(height: Espace.s),
          OutlinedButton(key: const Key('bouton-imprimer-pdf'), onPressed: _pdfEnCours ? null : _imprimer, child: Text(context.t.recuImprimer)),
          const SizedBox(height: Espace.xl),
          FilledButton(
            key: const Key('recu-nouvelle-vente'),
            onPressed: () => context.go('/ventes/nouvelle'),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEAF1FD), foregroundColor: Couleurs.nuit),
            child: Text(context.t.caisseTitre),
          ),
        ] else ...[
          if (v.resteAPayer > 0 && !v.annulee && widget.peutEncaisser && v.clientId != null) ...[
            FilledButton(key: const Key('bouton-encaisser-reste'), onPressed: _encaisserReste, child: Text(context.t.recuEncaisserReste)),
            const SizedBox(height: Espace.s),
          ],
          Row(children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('bouton-partager-pdf'),
                onPressed: _pdfEnCours ? null : _partager,
                child: _pdfEnCours ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.5)) : Text(context.t.recuPartager),
              ),
            ),
            if (widget.peutAnnuler && !v.annulee) ...[
              const SizedBox(width: Espace.m),
              Expanded(
                child: OutlinedButton(
                  key: const Key('bouton-annuler-vente'),
                  onPressed: _annuler,
                  style: OutlinedButton.styleFrom(foregroundColor: Couleurs.danger, side: const BorderSide(color: Color(0xFFF3AEB0))),
                  child: Text(context.t.venteAnnulerBouton),
                ),
              ),
            ],
          ]),
          if (widget.peutAnnuler && !v.annulee) ...[
            const SizedBox(height: Espace.xl),
            Text(context.t.recuAnnulationInfo, textAlign: TextAlign.center, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
          ],
        ],
      ],
    );
  }
}

class _LigneJaune extends StatelessWidget {
  const _LigneJaune(this.libelle, this.valeur, {this.gros = false, this.cle});

  final String libelle;
  final String valeur;
  final bool gros;
  final Key? cle;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(color: Couleurs.attention, fontSize: gros ? 17 : 14.5, fontWeight: gros ? FontWeight.w500 : FontWeight.w400);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(libelle, style: style),
        Text(valeur, key: cle, style: style.copyWith(fontWeight: FontWeight.w700)),
      ]),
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
  const _Ligne(this.libelle, this.valeur, {this.fort = false, this.cle});

  final String libelle;
  final String valeur;
  final bool fort;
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
          Text(libelle, style: style?.copyWith(color: fort ? null : Couleurs.texteSecondaire, fontWeight: fort ? FontWeight.w700 : null)),
          Text(valeur, key: cle, style: style?.copyWith(fontWeight: fort ? FontWeight.w700 : FontWeight.w600)),
        ],
      ),
    );
  }
}
