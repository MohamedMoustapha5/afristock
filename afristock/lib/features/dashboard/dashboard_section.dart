import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'dashboard_models.dart';
import 'dashboard_repository.dart';
import '../../core/langue.dart';

/// Bloc « Ventes » de l'accueil : chiffres du jour, courbe du chiffre d'affaires, meilleurs produits.
class DashboardSection extends ConsumerWidget {
  const DashboardSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tableau = ref.watch(dashboardProvider);

    return tableau.when(
      loading: () => const Card(
        child: SizedBox(height: 120, child: Center(child: CircularProgressIndicator())),
      ),
      error: (e, _) => Card(
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Row(children: [
            const IconeTeintee(Icons.cloud_off_rounded, couleur: Couleurs.texteSecondaire),
            const SizedBox(width: Espace.m),
            Expanded(
              child: Text(e is ApiException ? e.message : context.t.dashboardIndisponible,
                  style: Theme.of(context).textTheme.titleSmall),
            ),
            TextButton(onPressed: () => ref.invalidate(dashboardProvider), child: Text(context.t.communReessayer)),
          ]),
        ),
      ),
      data: (t) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitre(t.toutesLesVentes ? context.t.periodeAujourdhui : context.t.dashboardMesVentes),
          IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: _Indicateur(
                cle: const Key('kpi-ca-jour'),
                libelle: context.t.dashboardCa,
                valeur: formatFcfa(t.caAujourdhui),
                variation: t.variationJour,
                icone: Icons.trending_up_rounded,
              ),
            ),
            const SizedBox(width: Espace.m),
            Expanded(
              child: _Indicateur(
                cle: const Key('kpi-nb-ventes'),
                libelle: context.t.navVentes,
                valeur: '${t.ventesAujourdhui}',
                detail: t.ventesAujourdhui > 0 ? context.t.dashboardPanierMoyen(formatFcfa(t.panierMoyen)) : null,
                icone: Icons.receipt_long_outlined,
                couleur: Couleurs.succes,
              ),
            ),
          ])),
          const SizedBox(height: Espace.l),
          _CarteCourbe(t),
          if (t.topProduits.isNotEmpty) ...[
            const SizedBox(height: Espace.l),
            _CarteTopProduits(t),
          ],
        ],
      ),
    );
  }
}

class _Indicateur extends StatelessWidget {
  const _Indicateur({
    required this.cle,
    required this.libelle,
    required this.valeur,
    required this.icone,
    this.variation,
    this.detail,
    this.couleur = Couleurs.bleu,
  });

  final Key cle;
  final String libelle;
  final String valeur;
  final IconData icone;
  final double? variation;
  final String? detail;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    return Card(
      key: cle,
      child: Padding(
        padding: const EdgeInsets.all(Espace.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconeTeintee(icone, couleur: couleur, taille: 38),
            const SizedBox(height: Espace.m),
            Text(libelle, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(valeur, style: texte.titleLarge)),
            if (variation != null) Variation(variation!, suffixe: context.t.dashboardVsHier),
            if (detail != null) Text(detail!, style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret)),
          ],
        ),
      ),
    );
  }
}

/// Évolution en pourcentage : flèche verte en hausse, rouge en baisse.
class Variation extends StatelessWidget {
  const Variation(this.pct, {super.key, required this.suffixe});

  final double pct;
  final String suffixe;

  @override
  Widget build(BuildContext context) {
    final hausse = pct >= 0;
    final couleur = hausse ? Couleurs.succes : Couleurs.danger;
    final valeur = pct == pct.roundToDouble() ? pct.round().toString() : pct.toStringAsFixed(1).replaceAll('.', Langue.anglais ? '.' : ',');
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(hausse ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 14, color: couleur),
      const SizedBox(width: 2),
      Flexible(
        child: Text(
          '${hausse ? '+' : ''}$valeur % $suffixe',
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: couleur, fontWeight: FontWeight.w600),
        ),
      ),
    ]);
  }
}

class _CarteCourbe extends ConsumerWidget {
  const _CarteCourbe(this.t);

  final TableauDeBord t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texte = Theme.of(context).textTheme;
    final periode = ref.watch(periodeDashboardProvider);

    return Card(
      key: const Key('carte-courbe'),
      child: Padding(
        padding: const EdgeInsets.all(Espace.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(context.t.dashboardCa, style: texte.titleMedium)),
              for (final j in const [7, 30])
                Padding(
                  padding: const EdgeInsets.only(left: Espace.xs),
                  child: ChoiceChip(
                    key: Key('periode-$j'),
                    label: Text(context.t.dashboardJoursCourt(j)),
                    selected: periode == j,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => ref.read(periodeDashboardProvider.notifier).state = j,
                  ),
                ),
            ]),
            const SizedBox(height: Espace.s),
            Text(formatFcfa(t.caPeriode), key: const Key('ca-periode'), style: texte.headlineSmall),
            if (t.variationPeriode != null) Variation(t.variationPeriode!, suffixe: context.t.dashboardVsAvant(t.jours)),
            const SizedBox(height: Espace.l),
            SizedBox(
              height: 150,
              child: t.caPeriode == 0
                  ? Center(child: Text(context.t.dashboardAucuneVente, style: texte.bodyMedium?.copyWith(color: Couleurs.texteDiscret)))
                  : CustomPaint(painter: CourbePainter(t.serie), size: Size.infinite),
            ),
          ],
        ),
      ),
    );
  }
}

/// Histogramme du chiffre d'affaires par jour ; le dernier jour (aujourd'hui) est mis en avant.
class CourbePainter extends CustomPainter {
  CourbePainter(this.serie);

  final List<JourVentes> serie;

  @override
  void paint(Canvas canvas, Size size) {
    if (serie.isEmpty) return;
    final max = serie.map((j) => j.chiffreAffaires).reduce((a, b) => a > b ? a : b);
    if (max == 0) return;
    const bas = 18.0;
    final haut = size.height - bas;
    final pas = size.width / serie.length;
    final largeur = (pas * 0.6).clamp(3.0, 28.0);

    final ligne = Paint()
      ..color = Couleurs.bordure
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, haut), Offset(size.width, haut), ligne);

    for (var i = 0; i < serie.length; i++) {
      final j = serie[i];
      final h = j.chiffreAffaires / max * (haut - 4);
      final x = pas * i + (pas - largeur) / 2;
      final dernier = i == serie.length - 1;
      final barre = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, haut - h, largeur, h < 2 && j.chiffreAffaires > 0 ? 2 : h),
        topLeft: const Radius.circular(5),
        topRight: const Radius.circular(5),
      );
      canvas.drawRRect(barre, Paint()..color = dernier ? Couleurs.bleu : Couleurs.bleu.withValues(alpha: 0.30));

      // Étiquettes : tous les jours pour 7 jours, un sur cinq pour 30 jours.
      if (serie.length <= 7 || i % 5 == 0 || dernier) {
        final tp = TextPainter(
          text: TextSpan(
            text: '${j.date.day}/${j.date.month}',
            style: const TextStyle(fontSize: 10, color: Couleurs.texteDiscret),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x + largeur / 2 - tp.width / 2, haut + 4));
      }
    }
  }

  @override
  bool shouldRepaint(CourbePainter old) => old.serie != serie;
}

class _CarteTopProduits extends StatelessWidget {
  const _CarteTopProduits(this.t);

  final TableauDeBord t;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final max = t.topProduits.first.chiffreAffaires;
    return Card(
      key: const Key('carte-top-produits'),
      child: Padding(
        padding: const EdgeInsets.all(Espace.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t.dashboardMeilleurs(t.jours), style: texte.titleMedium),
            const SizedBox(height: Espace.m),
            for (final p in t.topProduits)
              Padding(
                padding: const EdgeInsets.only(bottom: Espace.m),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(p.designation, maxLines: 1, overflow: TextOverflow.ellipsis, style: texte.titleSmall)),
                    Text(formatFcfa(p.chiffreAffaires), style: texte.titleSmall),
                  ]),
                  Text('${formatQuantite(p.quantite)} ${libelleUnite(context, p.unite)}', style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret)),
                  const SizedBox(height: Espace.xs),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: max == 0 ? 0 : p.chiffreAffaires / max,
                      minHeight: 6,
                      backgroundColor: Couleurs.bleuClair,
                      valueColor: const AlwaysStoppedAnimation(Couleurs.bleu),
                    ),
                  ),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}
