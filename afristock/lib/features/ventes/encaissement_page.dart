import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/widgets/auth_scaffold.dart' show MessageErreur;
import '../stock/stock_providers.dart';
import 'caisse_page.dart';
import 'client_picker.dart';
import 'panier.dart';
import 'remise_et_mixte.dart';
import 'ventes_models.dart';
import 'ventes_repository.dart';
import '../../core/langue.dart';

/// Étape 2 d'une vente : vérifier le panier, choisir le client et encaisser (VEN-01 à VEN-03).
class EncaissementPage extends ConsumerStatefulWidget {
  const EncaissementPage({super.key, this.modeInitial});

  /// Mode choisi à la caisse : « especes » et « credit » ouvrent directement le paiement.
  final String? modeInitial;

  @override
  ConsumerState<EncaissementPage> createState() => _EncaissementPageState();
}

class _EncaissementPageState extends ConsumerState<EncaissementPage> {
  final _remise = TextEditingController();
  bool _enCours = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    if (widget.modeInitial == 'especes' || widget.modeInitial == 'credit') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.modeInitial == 'credit' ? _credit() : _payer(ModePaiement.especes);
      });
    }
  }

  @override
  void dispose() {
    _remise.dispose();
    super.dispose();
  }

  Future<void> _valider(List<PaiementSaisi> paiements) async {
    final panier = ref.read(panierProvider);
    setState(() {
      _enCours = true;
      _erreur = null;
    });

    try {
      final vente = await ref.read(ventesRepositoryProvider).creer(
            uuid: panier.uuid,
            lignes: panier.lignes,
            paiements: paiements,
            remise: panier.remise,
            clientId: panier.client?.id,
          );

      if (vente.enAttente) {
        // Pas de connexion : la vente est gardée sur l'appareil et partira dès que le réseau revient.
        ref.read(panierProvider.notifier).vider();
        ref.invalidate(caisseProduitsProvider);
        if (!mounted) return;
        setState(() => _enCours = false); // le bouton ne tourne plus pendant que la confirmation est affichée
        await showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
            icon: const Icon(Icons.cloud_off_rounded, color: Couleurs.attention, size: 36),
            title: Text(context.t.venteHorsLigneTitre),
            content: Text(context.t.venteHorsLigneMessage(formatFcfa(vente.total))),
            actions: [
              FilledButton(key: const Key('ok-vente-hors-ligne'), onPressed: () => Navigator.pop(context), child: Text(context.t.venteHorsLigneOk)),
            ],
          ),
        );
        if (mounted) GoRouter.of(context).go('/ventes');
        return;
      }

      ref.read(panierProvider.notifier).vider();
      ref.invalidate(ventesProvider);
      ref.invalidate(encaissementsJourProvider);
      ref.invalidate(caisseProduitsProvider);
      actualiserStock(ref); // le stock a baissé : alertes et liste des produits à jour

      if (!mounted) return;
      final routeur = GoRouter.of(context);
      routeur.go('/ventes');
      routeur.push('/ventes/${vente.id}?nouvelle=1');
    } on ApiException catch (e) {
      if (!mounted) return;
      ref.invalidate(caisseProduitsProvider); // un stock a peut-être changé entre-temps
      setState(() => _erreur = e.fieldErrors.isEmpty ? e.message : e.fieldErrors.values.join('\n'));
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  Future<void> _payer(ModePaiement mode) async {
    final panier = ref.read(panierProvider);
    final paiement = await showModalBottomSheet<PaiementSaisi>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PaiementSheet(mode: mode, total: panier.total, client: panier.client),
    );
    if (paiement != null) await _valider([paiement]);
  }

  /// Paiement en plusieurs modes (par exemple une partie en espèces et le reste en Mobile Money).
  Future<void> _mixte() async {
    final panier = ref.read(panierProvider);
    final paiements = await showModalBottomSheet<List<PaiementSaisi>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PaiementMixteSheet(total: panier.total, client: panier.client),
    );
    if (paiements != null && paiements.isNotEmpty) await _valider(paiements);
  }

  Future<void> _credit() async {
    final panier = ref.read(panierProvider);
    if (panier.client == null) {
      setState(() => _erreur = context.t.encaissementCreditManque);
      return;
    }
    final confirme = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.t.encaissementCreditTitre),
        content: Text(context.t.encaissementCreditMessage(formatFcfa(panier.total), panier.client!.nom)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t.communAnnuler)),
          FilledButton(
            key: const Key('confirmer-credit'),
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.t.communConfirmer),
          ),
        ],
      ),
    );
    if (confirme == true) await _valider(const []);
  }

  @override
  Widget build(BuildContext context) {
    final panier = ref.watch(panierProvider);
    final texte = Theme.of(context).textTheme;

    // Panier vidé (ex. après validation) : on ne reste pas sur un écran vide.
    if (panier.vide && !_enCours) {
      return Scaffold(
        appBar: AppBar(title: Text(context.t.encaissementPanier)),
        body: EtatVide(icone: Icons.shopping_basket_outlined, titre: context.t.encaissementPanierVide, message: context.t.encaissementAjoutezProduits),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.t.encaissementTitre)),
      body: ContenuCentre(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, Espace.xxl),
          children: [
            SectionTitre(context.t.encaissementArticles),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < panier.lignes.length; i++)
                    _LignePanier(panier.lignes[i], dernier: i == panier.lignes.length - 1),
                ],
              ),
            ),
            const SizedBox(height: Espace.l),
            SectionTitre(context.t.encaissementClient),
            Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const Key('choisir-client'),
                onTap: () async {
                  final r = await choisirClient(context);
                  if (r != null) ref.read(panierProvider.notifier).choisirClient(r.client);
                },
                child: Padding(
                  padding: const EdgeInsets.all(Espace.m),
                  child: Row(
                    children: [
                      const IconeTeintee(Icons.person_outline_rounded, taille: 40),
                      const SizedBox(width: Espace.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(panier.client?.nom ?? context.t.clientDePassage, style: texte.titleSmall),
                            Text(
                              panier.client == null
                                  ? context.t.encaissementClientAide
                                  : (panier.client!.soldeDette > 0 ? context.t.encaissementDoitDeja(formatFcfa(panier.client!.soldeDette)) : (panier.client!.telephone ?? context.t.encaissementAucuneDette)),
                              style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire),
                            ),
                          ],
                        ),
                      ),
                      if (panier.client != null)
                        IconButton(
                          key: const Key('retirer-client'),
                          tooltip: context.t.encaissementRetirerClient,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => ref.read(panierProvider.notifier).choisirClient(null),
                        )
                      else
                        const Icon(Icons.chevron_right_rounded, color: Couleurs.texteDiscret),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: Espace.l),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Espace.l),
                child: Column(
                  children: [
                    _Montant(context.t.recuSousTotal, formatFcfa(panier.sousTotal)),
                    const SizedBox(height: Espace.s),
                    Row(
                      children: [
                        Expanded(child: Text(context.t.recuRemise, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire))),
                        SizedBox(
                          width: 150,
                          child: TextField(
                            key: const Key('champ-remise'),
                            controller: _remise,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.end,
                            decoration: const InputDecoration(isDense: true, suffixText: 'FCFA', hintText: '0'),
                            onChanged: (v) => ref.read(panierProvider.notifier).remiseGlobale(parseMontant(v) ?? 0),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: Espace.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(context.t.encaissementTotalAPayer, style: texte.titleMedium),
                        Text(formatFcfa(panier.total), key: const Key('total-a-payer'), style: texte.headlineSmall?.copyWith(color: Couleurs.bleuProfond)),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(context.t.recuTvaIncluse, style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Espace.l),
            if (_erreur != null) MessageErreur(_erreur!),
            SectionTitre(context.t.encaissementEncaisserEn),
            if (_enCours)
              const Padding(padding: EdgeInsets.all(Espace.l), child: Center(child: CircularProgressIndicator()))
            else ...[
              Row(
                children: [
                  for (final m in ModePaiement.values) ...[
                    Expanded(
                      child: _BoutonMode(
                        key: Key('payer-${m.code}'),
                        mode: m,
                        onTap: () => _payer(m),
                      ),
                    ),
                    if (m != ModePaiement.values.last) const SizedBox(width: Espace.s),
                  ],
                ],
              ),
              const SizedBox(height: Espace.m),
              OutlinedButton.icon(
                key: const Key('payer-mixte'),
                onPressed: _mixte,
                icon: const Icon(Icons.call_split_rounded),
                label: Text(context.t.encaissementMixte),
              ),
              const SizedBox(height: Espace.s),
              OutlinedButton.icon(
                key: const Key('payer-credit'),
                onPressed: _credit,
                icon: const Icon(Icons.schedule_rounded),
                label: Text(context.t.encaissementCreditTitre),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Montant extends StatelessWidget {
  const _Montant(this.libelle, this.valeur);

  final String libelle;
  final String valeur;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(libelle, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
          Text(valeur, style: Theme.of(context).textTheme.titleSmall),
        ],
      );
}

class _BoutonMode extends StatelessWidget {
  const _BoutonMode({super.key, required this.mode, required this.onTap});

  final ModePaiement mode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icone, couleur) = switch (mode) {
      ModePaiement.especes => (Icons.payments_outlined, Couleurs.succes),
      ModePaiement.mtnMomo => (Icons.smartphone_rounded, Color(0xFFE0A100)),
      ModePaiement.orangeMoney => (Icons.smartphone_rounded, Color(0xFFEA6A00)),
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Espace.l, horizontal: Espace.xs),
          child: Column(
            children: [
              IconeTeintee(icone, couleur: couleur, taille: 40),
              const SizedBox(height: Espace.s),
              Text(mode.libelle(context.t), textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _LignePanier extends ConsumerWidget {
  const _LignePanier(this.ligne, {required this.dernier});

  final LignePanier ligne;
  final bool dernier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texte = Theme.of(context).textTheme;
    final p = ligne.produit;
    final notifier = ref.read(panierProvider.notifier);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Espace.m, vertical: Espace.s),
      decoration: BoxDecoration(border: dernier ? null : const Border(bottom: BorderSide(color: Couleurs.bordure))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nom, maxLines: 1, overflow: TextOverflow.ellipsis, style: texte.titleSmall),
                Text('${formatQuantite(ligne.quantite)} ${libelleUnite(context, p.unite)} × ${formatFcfa(p.prixVente)}',
                    style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
                if (ligne.remise > 0)
                  Text(context.t.encaissementRemiseLigne(formatFcfa(ligne.remise)),
                      key: Key('remise-affichee-${p.id}'), style: texte.bodySmall?.copyWith(color: Couleurs.succes, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Text(formatFcfa(ligne.total), key: Key('total-ligne-${p.id}'), style: texte.titleSmall),
          IconButton(
            key: Key('remise-ligne-${p.id}'),
            tooltip: context.t.encaissementRemiseAction,
            icon: Icon(Icons.sell_outlined, color: ligne.remise > 0 ? Couleurs.succes : Couleurs.texteDiscret),
            onPressed: () async {
              final r = await showDialog<int>(context: context, builder: (_) => DialogueRemiseLigne(ligne: ligne));
              if (r != null) notifier.remiseLigne(p.id, r);
            },
          ),
          IconButton(
            key: Key('retirer-${p.id}'),
            tooltip: context.t.communRetirer,
            icon: const Icon(Icons.delete_outline_rounded, color: Couleurs.texteDiscret),
            onPressed: () => notifier.retirer(p.id),
          ),
        ],
      ),
    );
  }
}

/// Saisie d'un paiement : montant reçu, rendu de monnaie (espèces) ou référence (Mobile Money).
class PaiementSheet extends StatefulWidget {
  const PaiementSheet({super.key, required this.mode, required this.total, required this.client});

  final ModePaiement mode;
  final int total;
  final Client? client;

  @override
  State<PaiementSheet> createState() => _PaiementSheetState();
}

class _PaiementSheetState extends State<PaiementSheet> {
  late final _montant = TextEditingController(text: widget.total.toString());
  final _reference = TextEditingController();

  @override
  void dispose() {
    _montant.dispose();
    _reference.dispose();
    super.dispose();
  }

  int get _recu => parseMontant(_montant.text) ?? 0;

  /// Ce qui est réellement encaissé : jamais plus que le total (le surplus est rendu au client).
  int get _encaisse => _recu.clamp(0, widget.total);

  int get _reste => widget.total - _encaisse;

  int get _rendu => _recu > widget.total ? _recu - widget.total : 0;

  bool get _valide => _recu > 0 && (_reste == 0 || widget.client != null);

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(Espace.xl, 0, Espace.xl, MediaQuery.viewInsetsOf(context).bottom + Espace.xl),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.mode.libelle(context.t), style: texte.titleLarge),
            const SizedBox(height: Espace.xs),
            Text(context.t.encaissementTotalAPayerDe(formatFcfa(widget.total)), style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
            const SizedBox(height: Espace.l),
            TextField(
              key: const Key('champ-montant-recu'),
              controller: _montant,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: widget.mode == ModePaiement.especes ? context.t.encaissementMontantRecu : context.t.encaissementMontantPaye,
                suffixText: 'FCFA',
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (widget.mode.estMobileMoney) ...[
              const SizedBox(height: Espace.m),
              TextField(
                key: const Key('champ-reference-paiement'),
                controller: _reference,
                decoration: InputDecoration(labelText: context.t.encaissementReference),
              ),
            ],
            const SizedBox(height: Espace.m),
            if (_rendu > 0 && widget.mode == ModePaiement.especes)
              _Bandeau(
                key: const Key('rendu-monnaie'),
                icone: Icons.currency_exchange_rounded,
                couleur: Couleurs.succes,
                fond: Couleurs.succesClair,
                texte: context.t.encaissementRendu(formatFcfa(_rendu)),
              ),
            if (_recu > 0 && _reste > 0)
              _Bandeau(
                key: const Key('reste-credit'),
                icone: Icons.schedule_rounded,
                couleur: widget.client == null ? Couleurs.danger : Couleurs.attention,
                fond: widget.client == null ? Couleurs.dangerClair : Couleurs.attentionClair,
                texte: widget.client == null
                    ? context.t.encaissementResteSansClient(formatFcfa(_reste))
                    : context.t.encaissementResteAvecClient(formatFcfa(_reste), widget.client!.nom),
              ),
            const SizedBox(height: Espace.m),
            FilledButton(
              key: const Key('valider-paiement'),
              onPressed: _valide
                  ? () => Navigator.pop(
                        context,
                        PaiementSaisi(widget.mode, _encaisse, reference: _reference.text.trim().isEmpty ? null : _reference.text.trim()),
                      )
                  : null,
              child: Text(_reste > 0 && _recu > 0 ? context.t.encaissementValiderPartiel : context.t.encaissementValiderVente),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bandeau extends StatelessWidget {
  const _Bandeau({super.key, required this.icone, required this.couleur, required this.fond, required this.texte});

  final IconData icone;
  final Color couleur;
  final Color fond;
  final String texte;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: Espace.s),
        padding: const EdgeInsets.all(Espace.m),
        decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(Rayon.moyen)),
        child: Row(children: [
          Icon(icone, color: couleur, size: 20),
          const SizedBox(width: Espace.s),
          Expanded(child: Text(texte, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: couleur, fontWeight: FontWeight.w600))),
        ]),
      );
}
