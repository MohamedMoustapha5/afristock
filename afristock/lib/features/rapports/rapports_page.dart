import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import '../dashboard/dashboard_models.dart';
import '../dashboard/dashboard_section.dart' show CourbePainter;
import 'rapports_models.dart';
import 'rapports_repository.dart';
import '../../core/langue.dart';

/// Rapports (maquette) : ventes, stock, dettes, marges et clôture de caisse, avec export Excel et PDF (RAP-01 à RAP-06).
class RapportsPage extends ConsumerStatefulWidget {
  const RapportsPage({super.key, this.initial});

  /// Rapport ouvert au départ (par exemple la clôture de caisse depuis l'onglet Plus).
  final TypeRapport? initial;

  @override
  ConsumerState<RapportsPage> createState() => _RapportsPageState();
}

class _RapportsPageState extends ConsumerState<RapportsPage> {
  late TypeRapport _type = widget.initial ?? TypeRapport.ventes;
  bool _export = false;

  @override
  void initState() {
    super.initState();
    // La clôture de caisse parle de la journée : on part d'aujourd'hui.
    if (_type == TypeRapport.cloture) {
      WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(periodeRapportProvider.notifier).state = PeriodeRapport.aujourdhui());
    }
  }

  Future<void> _exporter(FormatExport format) async {
    final periode = ref.read(periodeRapportProvider);
    setState(() => _export = true);
    try {
      final octets = await ref.read(rapportsRepositoryProvider).exporter(_type, format, periode);
      final nom = 'rapport-${_type.code}-${_jourCourt(DateTime.now())}.${format.code}';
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
    final voitTout = session?.peut('rapports.voir') ?? false;
    final types = voitTout ? TypeRapport.values : const [TypeRapport.cloture];
    if (!types.contains(_type)) _type = types.first;
    final texte = Theme.of(context).textTheme;

    final pied = peutExporter
        ? Padding(
            padding: const EdgeInsets.only(top: Espace.s),
            child: _export
                ? const Center(child: Padding(padding: EdgeInsets.all(Espace.m), child: CircularProgressIndicator()))
                : Row(children: [
                    Expanded(child: OutlinedButton(key: const Key('export-xlsx'), onPressed: () => _exporter(FormatExport.xlsx), child: Text(context.t.rapportsExcel))),
                    const SizedBox(width: Espace.m),
                    Expanded(child: FilledButton(key: const Key('export-pdf'), onPressed: () => _exporter(FormatExport.pdf), child: Text(context.t.rapportsExporterPdf))),
                  ]),
          )
        : const SizedBox.shrink();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ContenuCentre(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Espace.xs, Espace.xs, Espace.l, Espace.s),
                child: Row(children: [
                  BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/')),
                  Expanded(child: Text(context.t.homeRapportsTitre, style: texte.headlineSmall?.copyWith(fontSize: 24, color: Couleurs.nuit))),
                  if (_type != TypeRapport.stock) const _MenuPeriode(),
                ]),
              ),
              SizedBox(
                height: 46,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: Espace.l),
                  children: [
                    for (final t in types)
                      Padding(
                        padding: const EdgeInsets.only(right: Espace.s),
                        child: ChoiceChip(
                          key: Key('onglet-${t.code}'),
                          label: Text(t.libelle(context.t)),
                          selected: _type == t,
                          onSelected: (_) {
                            setState(() => _type = t);
                            if (t == TypeRapport.cloture) ref.read(periodeRapportProvider.notifier).state = PeriodeRapport.aujourdhui();
                          },
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: switch (_type) {
                  TypeRapport.ventes => _VuePeriodeVentes(pied: pied),
                  TypeRapport.stock => _VueStock(pied: pied),
                  TypeRapport.dettes => _VueDettes(pied: pied),
                  TypeRapport.marges => _VueMarges(pied: pied),
                  TypeRapport.cloture => _VueCloture(pied: pied),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
String _jourCourt(DateTime d) =>
    '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

/// Pastille de la période (« Ce mois ») ; un toucher ouvre le choix : aujourd'hui, 7 jours, ce mois, dates libres.
class _MenuPeriode extends ConsumerWidget {
  const _MenuPeriode();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periode = ref.watch(periodeRapportProvider);
    final presets = [PeriodeRapport.aujourdhui(), PeriodeRapport.septJours(), PeriodeRapport.ceMois()];

    return PopupMenuButton<String>(
      key: const Key('menu-periode'),
      tooltip: context.t.rapportsChoisir,
      onSelected: (code) async {
        if (code == 'perso') {
          final maintenant = DateTime.now();
          final r = await showDateRangePicker(
            context: context,
            firstDate: DateTime(maintenant.year - 3),
            lastDate: maintenant,
            initialDateRange: DateTimeRange(start: periode.du, end: periode.au),
          );
          if (r != null) ref.read(periodeRapportProvider.notifier).state = PeriodeRapport('perso', r.start, r.end);
        } else {
          ref.read(periodeRapportProvider.notifier).state = presets.firstWhere((p) => p.code == code);
        }
      },
      itemBuilder: (_) => [
        for (final p in presets) PopupMenuItem(value: p.code, key: Key('periode-${p.code}'), child: Text(p.libelle(context.t))),
        PopupMenuItem(value: 'perso', key: const Key('periode-perso'), child: Text(context.t.rapportsChoisir)),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: const Color(0xFFDCE9FD), borderRadius: BorderRadius.circular(20)),
        child: Text(periode.libelle(context.t), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF1E40AF))),
      ),
    );
  }
}

/// Dates de la période, sous le contenu du rapport.
class _LibellePeriode extends ConsumerWidget {
  const _LibellePeriode();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periode = ref.watch(periodeRapportProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: Espace.m),
      child: Text(
        periode.du == periode.au ? context.t.rapportsLe(_date(periode.du)) : context.t.rapportsDuAu(_date(periode.du), _date(periode.au)),
        key: const Key('libelle-periode'),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Couleurs.texteSecondaire),
      ),
    );
  }
}
String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Squelette commun : chargement, erreur avec « Réessayer », tirer pour rafraîchir.
class _Vue<T> extends ConsumerWidget {
  const _Vue({required this.fournisseur, required this.construire, required this.pied, this.avecPeriode = true});

  final AutoDisposeFutureProvider<T> fournisseur;
  final List<Widget> Function(BuildContext, T) construire;
  final Widget pied;
  final bool avecPeriode;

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
            children: [if (avecPeriode) const _LibellePeriode(), ...construire(context, d), pied],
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
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(valeur, style: t.titleMedium?.copyWith(color: couleur, fontWeight: FontWeight.w700))),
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

class _VuePeriodeVentes extends ConsumerWidget {
  const _VuePeriodeVentes({required this.pied});

  final Widget pied;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Vue<RapportVentes>(
        fournisseur: rapportVentesProvider,
        pied: pied,
        construire: (context, r) => [
          _CarteJours(r),
          if (r.parProduit.isNotEmpty) ...[
            _CarteMeilleurs(r.parProduit),
            const SizedBox(height: Espace.m),
          ],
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
  const _VueStock({required this.pied});

  final Widget pied;

  @override
  Widget build(BuildContext context) => _Vue<RapportStock>(
        fournisseur: rapportStockProvider,
        pied: pied,
        avecPeriode: false,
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
  const _VueDettes({required this.pied});

  final Widget pied;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Vue<RapportDettes>(
        fournisseur: rapportDettesProvider,
        pied: pied,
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

/// « Ventes sur 7 jours » : total de la période et histogramme jour par jour.
class _CarteJours extends ConsumerWidget {
  const _CarteJours(this.r);

  final RapportVentes r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periode = ref.watch(periodeRapportProvider);
    final nbJours = periode.au.difference(periode.du).inDays + 1;
    final parDate = {for (final j in r.parJour) DateTime(j.date.year, j.date.month, j.date.day): j.chiffreAffaires};
    // Les jours sans vente n'existent pas dans la réponse : on les complète pour que le graphique soit régulier.
    final serie = nbJours <= 31
        ? [
            for (var i = 0; i < nbJours; i++)
              JourVentes(
                date: DateTime(periode.du.year, periode.du.month, periode.du.day + i),
                chiffreAffaires: parDate[DateTime(periode.du.year, periode.du.month, periode.du.day + i)] ?? 0,
                nombreVentes: 0,
              ),
          ]
        : [for (final j in r.parJour) JourVentes(date: j.date, chiffreAffaires: j.chiffreAffaires, nombreVentes: 0)];
    final texte = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: Espace.m),
      child: Card(
        key: const Key('rv-jours'),
        child: Padding(
          padding: const EdgeInsets.all(Espace.l),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(nbJours == 1 ? context.t.rapportsVentesDuJour : context.t.rapportsVentesSur(nbJours), style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
            const SizedBox(height: 2),
            Text.rich(TextSpan(children: [
              TextSpan(text: formatNombre(r.chiffreAffaires), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
              const TextSpan(text: ' FCFA', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Couleurs.texteSecondaire)),
            ])),
            const SizedBox(height: Espace.m),
            SizedBox(
              height: 150,
              child: r.chiffreAffaires == 0 || serie.length < 2
                  ? Center(child: Text(context.t.rapportsAucuneVente, style: texte.bodyMedium?.copyWith(color: Couleurs.texteDiscret)))
                  : CustomPaint(painter: CourbePainter(serie), size: Size.infinite),
            ),
          ]),
        ),
      ),
    );
  }
}

/// « Meilleurs produits » : les cinq premiers, avec les quantités vendues.
class _CarteMeilleurs extends StatelessWidget {
  const _CarteMeilleurs(this.produits);

  final List<LigneProduit> produits;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final premiers = produits.take(5).toList();
    return Card(
      key: const Key('rv-meilleurs'),
      child: Padding(
        padding: const EdgeInsets.all(Espace.l),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.t.rapportsMeilleursProduits, style: texte.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: Espace.xs),
          for (var i = 0; i < premiers.length; i++) ...[
            if (i > 0) const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Espace.s),
              child: Row(children: [
                Expanded(child: Text(premiers[i].designation, maxLines: 1, overflow: TextOverflow.ellipsis, style: texte.bodyLarge)),
                Text('${formatQuantite(premiers[i].quantite)} ${libelleUnite(context, premiers[i].unite)}', style: texte.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}

/// RAP-05 : marges par produit.
class _VueMarges extends StatelessWidget {
  const _VueMarges({required this.pied});

  final Widget pied;

  @override
  Widget build(BuildContext context) => _Vue<RapportMarges>(
        fournisseur: rapportMargesProvider,
        pied: pied,
        construire: (context, r) => [
          _grille([
            _Chiffre(context.t.dashboardCa, formatFcfa(r.chiffreAffaires), key: const Key('rm-ca')),
            _Chiffre(context.t.rapportsCoutAchat, formatFcfa(r.cout), key: const Key('rm-cout')),
            _Chiffre(context.t.rapportsMarge, formatFcfa(r.marge), key: const Key('rm-marge'), couleur: r.marge >= 0 ? Couleurs.succes : Couleurs.danger),
            _Chiffre(context.t.rapportsTauxMarge, r.tauxMarge == null ? '—' : '${_pct(r.tauxMarge!)} %', key: const Key('rm-taux')),
          ]),
          if (r.parProduit.isEmpty)
            EtatVide(icone: Icons.receipt_long_outlined, titre: context.t.rapportsAucuneVente)
          else ...[
            SectionTitre(context.t.rapportsParProduit),
            _lignes(context, [
              for (final p in r.parProduit)
                (p.designation, p.tauxMarge == null ? null : context.t.rapportsTauxLigne(_pct(p.tauxMarge!)), formatFcfa(p.marge)),
            ], cle: const Key('rm-produits')),
          ],
        ],
      );
}

String _pct(double v) => (v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1).replaceAll('.', Langue.anglais ? '.' : ','));

/// RAP-06 : clôture de caisse. L'espèce comptée à la main est comparée à l'espèce attendue.
class _VueCloture extends ConsumerStatefulWidget {
  const _VueCloture({required this.pied});

  final Widget pied;

  @override
  ConsumerState<_VueCloture> createState() => _VueClotureState();
}

class _VueClotureState extends ConsumerState<_VueCloture> {
  final _comptees = TextEditingController();

  @override
  void dispose() {
    _comptees.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Vue<RapportCloture>(
        fournisseur: rapportClotureProvider,
        pied: widget.pied,
        construire: (context, r) {
          final comptees = parMontantSigne(_comptees.text);
          final ecart = comptees == null ? null : comptees - r.especes;
          return [
            _grille([
              _Chiffre(context.t.clotureTotalEncaisse, formatFcfa(r.totalEncaisse), key: const Key('rc-total'), couleur: Couleurs.succes),
              _Chiffre(context.t.clotureEspecesAttendues, formatFcfa(r.especes), key: const Key('rc-especes')),
              _Chiffre(context.t.navVentes, '${r.nombreVentes}'),
              _Chiffre(context.t.dashboardCa, formatFcfa(r.chiffreAffaires)),
              _Chiffre(context.t.clotureACredit, formatFcfa(r.aCredit), couleur: r.aCredit > 0 ? Couleurs.attention : null),
              _Chiffre(context.t.rapportsAnnulees, '${r.annulees}', couleur: r.annulees > 0 ? Couleurs.danger : null),
            ]),
            if (r.dontRemboursements > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: Espace.m),
                child: Text(context.t.rapportsDontRemb(formatFcfa(r.dontRemboursements)),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Espace.l),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  TextField(
                    key: const Key('cloture-especes-comptees'),
                    controller: _comptees,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(labelText: context.t.clotureEspecesComptees, suffixText: 'FCFA'),
                  ),
                  if (ecart != null) ...[
                    const SizedBox(height: Espace.m),
                    Pastille(
                      key: const Key('cloture-ecart'),
                      ecart == 0 ? context.t.clotureEcartNul : context.t.clotureEcart('${ecart > 0 ? '+' : ''}${formatNombre(ecart)}'),
                      couleur: ecart == 0 ? Couleurs.succes : Couleurs.danger,
                      fond: ecart == 0 ? Couleurs.succesClair : Couleurs.dangerClair,
                    ),
                  ],
                ]),
              ),
            ),
            const SizedBox(height: Espace.l),
            if (r.parMode.isNotEmpty) ...[
              SectionTitre(context.t.rapportsEncParMode),
              _lignes(context, [for (final m in r.parMode) (m.$1, null, formatFcfa(m.$2))], cle: const Key('rc-modes')),
              const SizedBox(height: Espace.l),
            ],
            if (r.parVendeur.isNotEmpty) ...[
              SectionTitre(context.t.rapportsParVendeur),
              _lignes(context, [
                for (final v in r.parVendeur)
                  (
                    v.vendeur,
                    [
                      if ((v.modes['especes'] ?? 0) > 0) '${context.t.modeEspeces} ${formatNombre(v.modes['especes']!)}',
                      if ((v.modes['mtn_momo'] ?? 0) > 0) 'MTN ${formatNombre(v.modes['mtn_momo']!)}',
                      if ((v.modes['orange_money'] ?? 0) > 0) 'Orange ${formatNombre(v.modes['orange_money']!)}',
                    ].join(' · '),
                    formatFcfa(v.total),
                  ),
              ], cle: const Key('rc-vendeurs')),
              const SizedBox(height: Espace.l),
            ],
          ];
        },
      );
}

/// Montant saisi (chiffres seulement) ; `null` si vide ou invalide.
int? parMontantSigne(String texte) => parseMontant(texte);
