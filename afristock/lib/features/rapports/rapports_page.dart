import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import 'rapports_models.dart';
import 'rapports_repository.dart';
import '../../core/langue.dart';

/// Rapports de ventes, de stock, de dettes et d'encaissements, avec export PDF et Excel (RAP-01 à RAP-04).
class RapportsPage extends ConsumerStatefulWidget {
  const RapportsPage({super.key});

  @override
  ConsumerState<RapportsPage> createState() => _RapportsPageState();
}

class _RapportsPageState extends ConsumerState<RapportsPage> with SingleTickerProviderStateMixin {
  late final _onglets = TabController(length: TypeRapport.values.length, vsync: this)..addListener(() => setState(() {}));
  bool _export = false;

  @override
  void dispose() {
    _onglets.dispose();
    super.dispose();
  }

  Future<void> _exporter(FormatExport format) async {
    final type = TypeRapport.values[_onglets.index];
    final periode = ref.read(periodeRapportProvider);
    setState(() => _export = true);
    try {
      final octets = await ref.read(rapportsRepositoryProvider).exporter(type, format, periode);
      final nom = 'rapport-${type.code}-${_jourCourt(DateTime.now())}.${format.code}';
      await ref.read(partageFichierProvider)(octets, nom, format.mime);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _export = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).valueOrNull;
    final peutExporter = session?.peut('rapports.exporter') ?? false;
    final surStock = TypeRapport.values[_onglets.index] == TypeRapport.stock;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t.homeRapportsTitre),
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/')),
        actions: [
          if (peutExporter)
            _export
                ? const Padding(padding: EdgeInsets.all(Espace.l), child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)))
                : PopupMenuButton<FormatExport>(
                    key: const Key('menu-export'),
                    tooltip: context.t.rapportsExporter,
                    icon: const Icon(Icons.ios_share_rounded),
                    onSelected: _exporter,
                    itemBuilder: (_) => [
                      for (final f in FormatExport.values)
                        PopupMenuItem(value: f, key: Key('export-${f.code}'), child: Text(context.t.rapportsExporterEn(f.libelle))),
                    ],
                  ),
        ],
        bottom: TabBar(
          controller: _onglets,
          tabs: [for (final t in TypeRapport.values) Tab(key: Key('onglet-${t.code}'), text: t.libelle(context.t))],
        ),
      ),
      body: Column(
        children: [
          if (!surStock) const _ChoixPeriode(),
          Expanded(
            child: TabBarView(
              controller: _onglets,
              children: const [_VuePeriodeVentes(), _VueStock(), _VueDettes()],
            ),
          ),
        ],
      ),
    );
  }
}

String _jourCourt(DateTime d) =>
    '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

class _ChoixPeriode extends ConsumerWidget {
  const _ChoixPeriode();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periode = ref.watch(periodeRapportProvider);
    final presets = [PeriodeRapport.aujourdhui(), PeriodeRapport.septJours(), PeriodeRapport.ceMois()];

    return ContenuCentre(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Espace.l, Espace.m, Espace.l, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final p in presets)
                  Padding(
                    padding: const EdgeInsets.only(right: Espace.s),
                    child: ChoiceChip(
                      key: Key('periode-${p.code}'),
                      label: Text(p.libelle(context.t)),
                      selected: periode.code == p.code,
                      showCheckmark: false,
                      onSelected: (_) => ref.read(periodeRapportProvider.notifier).state = p,
                    ),
                  ),
                ChoiceChip(
                  key: const Key('periode-perso'),
                  avatar: const Icon(Icons.date_range_rounded, size: 18),
                  label: Text(context.t.rapportsChoisir),
                  selected: periode.code == 'perso',
                  showCheckmark: false,
                  onSelected: (_) async {
                    final maintenant = DateTime.now();
                    final r = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(maintenant.year - 3),
                      lastDate: maintenant,
                      initialDateRange: DateTimeRange(start: periode.du, end: periode.au),
                    );
                    if (r != null) ref.read(periodeRapportProvider.notifier).state = PeriodeRapport('perso', r.start, r.end);
                  },
                ),
              ]),
            ),
            const SizedBox(height: Espace.s),
            Text(
              periode.du == periode.au ? context.t.rapportsLe(_date(periode.du)) : context.t.rapportsDuAu(_date(periode.du), _date(periode.au)),
              key: const Key('libelle-periode'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Couleurs.texteSecondaire),
            ),
          ],
        ),
      ),
    );
  }
}

String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Squelette commun : chargement, erreur avec « Réessayer », tirer pour rafraîchir.
class _Vue<T> extends ConsumerWidget {
  const _Vue({required this.fournisseur, required this.construire});

  final AutoDisposeFutureProvider<T> fournisseur;
  final List<Widget> Function(BuildContext, T) construire;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final donnees = ref.watch(fournisseur);
    return donnees.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EtatErreur(
        message: e is ApiException ? e.message : context.t.communChargementImpossible,
        onRetry: () => ref.invalidate(fournisseur),
      ),
      data: (d) => RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(fournisseur);
          await ref.read(fournisseur.future);
        },
        child: ContenuCentre(
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(Espace.l, Espace.m, Espace.l, Espace.xxl),
            children: construire(context, d),
          ),
        ),
      ),
    );
  }
}

class _Chiffre extends StatelessWidget {
  const _Chiffre(this.libelle, this.valeur, {super.key, this.couleur});

  final String libelle;
  final String valeur;
  final Color? couleur;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Espace.m),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(libelle, style: t.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
          const SizedBox(height: 2),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(valeur, style: t.titleMedium?.copyWith(color: couleur))),
        ]),
      ),
    );
  }
}

Widget _grille(List<Widget> cartes) => Column(children: [
      for (var i = 0; i < cartes.length; i += 2)
        Padding(
          padding: const EdgeInsets.only(bottom: Espace.m),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: cartes[i]),
              const SizedBox(width: Espace.m),
              Expanded(child: i + 1 < cartes.length ? cartes[i + 1] : const SizedBox.shrink()),
            ]),
          ),
        ),
    ]);

Widget _lignes(BuildContext context, List<(String titre, String? sous, String droite)> lignes, {Key? cle}) => Card(
      key: cle,
      child: Column(children: [
        for (var i = 0; i < lignes.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: Espace.m),
            decoration: BoxDecoration(border: i == lignes.length - 1 ? null : const Border(bottom: BorderSide(color: Couleurs.bordure))),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(lignes[i].$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                  if (lignes[i].$2 != null)
                    Text(lignes[i].$2!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Couleurs.texteDiscret)),
                ]),
              ),
              Text(lignes[i].$3, style: Theme.of(context).textTheme.titleSmall),
            ]),
          ),
      ]),
    );

class _VuePeriodeVentes extends StatelessWidget {
  const _VuePeriodeVentes();

  @override
  Widget build(BuildContext context) => _Vue<RapportVentes>(
        fournisseur: rapportVentesProvider,
        construire: (context, r) => [
          _grille([
            _Chiffre(context.t.dashboardCa, formatFcfa(r.chiffreAffaires), key: const Key('rv-ca')),
            _Chiffre(context.t.navVentes, '${r.nombreVentes}', key: const Key('rv-nb')),
            _Chiffre(context.t.rapportsPanierMoyen, formatFcfa(r.panierMoyen)),
            _Chiffre(context.t.recuTvaIncluse, formatFcfa(r.tva)),
            _Chiffre(context.t.rapportsRemises, formatFcfa(r.remises)),
            _Chiffre(context.t.rapportsAnnulees, '${r.ventesAnnulees}', couleur: r.ventesAnnulees > 0 ? Couleurs.danger : null),
          ]),
          if (r.nombreVentes == 0)
            EtatVide(icone: Icons.receipt_long_outlined, titre: context.t.rapportsAucuneVente)
          else ...[
            SectionTitre(context.t.rapportsParVendeur),
            _lignes(context, [for (final v in r.parVendeur) (v.vendeur, context.t.rapportsNbVentes(v.nombreVentes), formatFcfa(v.chiffreAffaires))],
                cle: const Key('rv-vendeurs')),
            const SizedBox(height: Espace.l),
            SectionTitre(context.t.rapportsParProduit),
            _lignes(context, [for (final p in r.parProduit) (p.designation, '${formatQuantite(p.quantite)} ${libelleUnite(context, p.unite)}', formatFcfa(p.chiffreAffaires))],
                cle: const Key('rv-produits')),
          ],
        ],
      );
}

class _VueStock extends StatelessWidget {
  const _VueStock();

  @override
  Widget build(BuildContext context) => _Vue<RapportStock>(
        fournisseur: rapportStockProvider,
        construire: (context, r) => [
          _grille([
            _Chiffre(context.t.rapportsProduitsEnStock, '${r.produits}'),
            _Chiffre(context.t.rapportsValeurAchat, formatFcfa(r.valeurAchat), key: const Key('rs-valeur-achat')),
            _Chiffre(context.t.rapportsValeurVente, formatFcfa(r.valeurVente)),
            _Chiffre(context.t.rapportsMarge, formatFcfa(r.margePotentielle), couleur: Couleurs.succes),
            _Chiffre(context.t.homeRuptures, '${r.ruptures}', couleur: r.ruptures > 0 ? Couleurs.danger : null),
            _Chiffre(context.t.rapportsStocksBas, '${r.bas}', couleur: r.bas > 0 ? Couleurs.attention : null),
          ]),
          SectionTitre(context.t.rapportsAReappro),
          if (r.aReapprovisionner.isEmpty)
            EtatVide(icone: Icons.verified_outlined, titre: context.t.rapportsStockOk)
          else
            _lignes(context, [
              for (final l in r.aReapprovisionner)
                (l.nom, l.etat == 'rupture' ? context.t.etatRupture : context.t.rapportsSeuil('${formatQuantite(l.seuil)} ${libelleUnite(context, l.unite)}'), '${formatQuantite(l.stock)} ${l.unite}'),
            ], cle: const Key('rs-a-reappro')),
        ],
      );
}

class _VueDettes extends ConsumerWidget {
  const _VueDettes();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Vue<RapportDettes>(
        fournisseur: rapportDettesProvider,
        construire: (context, r) => [
          _grille([
            _Chiffre(context.t.clientsARecevoir, formatFcfa(r.totalDu), key: const Key('rd-du'), couleur: r.totalDu > 0 ? Couleurs.attention : Couleurs.succes),
            _Chiffre(context.t.rapportsEncaisse, formatFcfa(r.totalEncaisse), key: const Key('rd-encaisse'), couleur: Couleurs.succes),
          ]),
          if (r.dontRemboursements > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: Espace.m),
              child: Text(context.t.rapportsDontRemb(formatFcfa(r.dontRemboursements)),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
            ),
          if (r.parMode.isNotEmpty) ...[
            SectionTitre(context.t.rapportsEncParMode),
            _lignes(context, [for (final m in r.parMode) (m.$1, null, formatFcfa(m.$2))], cle: const Key('rd-modes')),
            const SizedBox(height: Espace.l),
          ],
          SectionTitre(context.t.rapportsClientsDoivent),
          if (r.clients.isEmpty)
            EtatVide(icone: Icons.verified_outlined, titre: context.t.rapportsAucunDebiteur)
          else
            Card(
              key: const Key('rd-clients'),
              child: Column(children: [
                for (var i = 0; i < r.clients.length; i++)
                  InkWell(
                    key: Key('rd-client-${r.clients[i].id}'),
                    onTap: () => context.push('/clients/${r.clients[i].id}'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: Espace.m),
                      decoration: BoxDecoration(border: i == r.clients.length - 1 ? null : const Border(bottom: BorderSide(color: Couleurs.bordure))),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(r.clients[i].nom, style: Theme.of(context).textTheme.titleSmall),
                            Text(
                              context.t.rapportsDetteLigne(r.clients[i].nombreDettes, _anciennete(context, r.clients[i].ancienneteJours)),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: r.clients[i].ancienneteJours > 30 ? Couleurs.danger : Couleurs.texteDiscret),
                            ),
                          ]),
                        ),
                        Text(formatFcfa(r.clients[i].totalDu), style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Couleurs.attention)),
                      ]),
                    ),
                  ),
              ]),
            ),
        ],
      );
}

String _anciennete(BuildContext context, int jours) =>
    jours == 0 ? context.t.rapportsAnciennete0 : (jours == 1 ? context.t.rapportsAnciennete1 : context.t.rapportsAncienneteN(jours));
