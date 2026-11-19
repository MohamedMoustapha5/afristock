import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'dashboard_models.dart';
import 'dashboard_repository.dart';
import '../../core/langue.dart';

/// Corps du tableau de bord de l'accueil (maquette) : quatre cartes d'indicateurs, courbe du chiffre
/// d'affaires, puis le contenu `milieu` (alerte de stock, bouton « Nouvelle vente »), puis les meilleurs produits.
class DashboardSection extends ConsumerWidget {
  const DashboardSection({super.key, this.milieu = const [], this.onDettes, this.onProduits, this.onClients});

  /// Widgets affichés sous la courbe, quel que soit l'état du chargement.
  final List<Widget> milieu;
  final VoidCallback? onDettes;
  final VoidCallback? onProduits;
  final VoidCallback? onClients;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tableau = ref.watch(dashboardProvider);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      tableau.when(
        loading: () => const Card(child: SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))),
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
        data: (t) {
          final cartes = <Widget>[
            _Indicateur(
              cle: const Key('kpi-ca-jour'),
              libelle: t.toutesLesVentes ? context.t.homeVentesDuJour : context.t.dashboardMesVentes,
              valeur: formatNombre(t.caAujourdhui),
              unite: 'FCFA',
              detail: t.variationJour == null ? null : _texteVariation(t.variationJour!),
              couleurDetail: (t.variationJour ?? 0) >= 0 ? Couleurs.succes : Couleurs.danger,
            ),
            if (t.produits != null)
              _Indicateur(
                cle: const Key('kpi-produits'),
                libelle: context.t.homeProduits,
                valeur: formatNombre(t.produits!),
                detail: context.t.homeStockTotal(formatQuantite(t.stockTotal)),
                couleurDetail: Couleurs.texteSecondaire,
                onTap: onProduits,
              ),
            if (t.clients != null)
              _Indicateur(
                cle: const Key('kpi-clients'),
                libelle: context.t.homeClients,
                valeur: formatNombre(t.clients!),
                detail: t.dettesEchues > 0 ? context.t.homeDettesARelancer(t.dettesEchues) : null,
                couleurDetail: Couleurs.attention,
                onTap: onClients,
              ),
            if (t.dettesTotal != null)
              _Indicateur(
                cle: const Key('kpi-dettes'),
                libelle: context.t.homeDettesEnCours,
                valeur: formatNombre(t.dettesTotal!),
                unite: 'F',
                detail: context.t.homeNClients(t.dettesDebiteurs),
                couleurDetail: Couleurs.texteSecondaire,
                onTap: onDettes,
              ),
          ];
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < cartes.length; i += 2) ...[
              if (i > 0) const SizedBox(height: Espace.m),
              IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(child: cartes[i]),
                  const SizedBox(width: Espace.m),
                  Expanded(child: i + 1 < cartes.length ? cartes[i + 1] : const SizedBox.shrink()),
                ]),
              ),
            ],
            const SizedBox(height: Espace.m),
            _CarteCourbe(t),
          ]);
        },
      ),
      for (final w in milieu) ...[const SizedBox(height: Espace.m), w],
      if (tableau.valueOrNull case final t? when t.topProduits.isNotEmpty) ...[
        const SizedBox(height: Espace.l),
        _CarteTopProduits(t),
      ],
    ]);
  }
}

String _texteVariation(double pct) {
  final valeur = pct == pct.roundToDouble() ? pct.round().toString() : pct.toStringAsFixed(1).replaceAll('.', Langue.anglais ? '.' : ',');
  return '${pct >= 0 ? '+' : ''}$valeur %';
}

class _Indicateur extends StatelessWidget {
  const _Indicateur({
    required this.cle,
    required this.libelle,
    required this.valeur,
    this.unite,
    this.detail,
    this.couleurDetail = Couleurs.texteSecondaire,
    this.onTap,
  });

  final Key cle;
  final String libelle;
  final String valeur;
  final String? unite;
  final String? detail;
  final Color couleurDetail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    return Card(
      key: cle,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Espace.l, Espace.l, Espace.m, Espace.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(libelle, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: valeur, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Couleurs.nuit)),
                  if (unite != null)
                    TextSpan(text: ' $unite', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Couleurs.texteSecondaire)),
                ])),
              ),
              if (detail != null)
                Text(detail!, style: texte.bodyMedium?.copyWith(color: couleurDetail, fontWeight: couleurDetail == Couleurs.texteSecondaire ? FontWeight.w400 : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Évolution en pourcentage : texte vert en hausse, rouge en baisse.
class Variation extends StatelessWidget {
  const Variation(this.pct, {super.key, this.suffixe});

  final double pct;
  final String? suffixe;

  @override
  Widget build(BuildContext context) {
    final couleur = pct >= 0 ? Couleurs.succes : Couleurs.danger;
    return Text(
      '${_texteVariation(pct)}${suffixe == null ? '' : ' $suffixe'}',
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: couleur, fontWeight: FontWeight.w600),
    );
  }
}

class _CarteCourbe extends ConsumerWidget {
  const _CarteCourbe(this.t);

  final TableauDeBord t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texte = Theme.of(context).textTheme;
    final periode = ref.watch(periodeDashboardProvider);
    final v = t.variationPeriode;

    return Card(
      key: const Key('carte-courbe'),
      child: Padding(
        padding: const EdgeInsets.all(Espace.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(context.t.dashboardCa, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire))),
              if (v != null)
                Container(
                  key: const Key('variation-periode'),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: v >= 0 ? Couleurs.succesClair : Couleurs.dangerClair,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_texteVariation(v)} ${context.t.dashboardVsAvant(t.jours)}',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: v >= 0 ? Couleurs.succes : Couleurs.danger),
                  ),
                ),
            ]),
            const SizedBox(height: 2),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: formatNombre(t.caPeriode), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                const TextSpan(text: ' FCFA', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Couleurs.texteSecondaire)),
              ]),
              key: const Key('ca-periode'),
            ),
            const SizedBox(height: Espace.m),
            SizedBox(
              height: 130,
              child: t.caPeriode == 0
                  ? Center(child: Text(context.t.dashboardAucuneVente, style: texte.bodyMedium?.copyWith(color: Couleurs.texteDiscret)))
                  : CustomPaint(painter: CourbeAirePainter(t.serie), size: Size.infinite),
            ),
            const SizedBox(height: Espace.s),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final j in const [7, 30])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Espace.xs),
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
          ],
        ),
      ),
    );
  }
}

/// Courbe lissée du chiffre d'affaires, surface teintée en dessous (maquette de l'accueil).
class CourbeAirePainter extends CustomPainter {
  CourbeAirePainter(this.serie);

  final List<JourVentes> serie;

  @override
  void paint(Canvas canvas, Size size) {
    if (serie.length < 2) return;
    final max = serie.map((j) => j.chiffreAffaires).reduce((a, b) => a > b ? a : b);
    if (max == 0) return;
    const haut = 6.0;
    final bas = size.height;
    final pas = size.width / (serie.length - 1);
    final points = [
      for (var i = 0; i < serie.length; i++)
        Offset(pas * i, bas - (serie[i].chiffreAffaires / max) * (bas - haut)),
    ];

    // Courbe de Catmull-Rom convertie en Bézier : passe par chaque jour sans angles.
    final ligne = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = i == 0 ? points[i] : points[i - 1];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = i + 2 < points.length ? points[i + 2] : p2;
      double borne(double y) => y.clamp(haut, bas);
      ligne.cubicTo(
        p1.dx + (p2.dx - p0.dx) / 6,
        borne(p1.dy + (p2.dy - p0.dy) / 6),
        p2.dx - (p3.dx - p1.dx) / 6,
        borne(p2.dy - (p3.dy - p1.dy) / 6),
        p2.dx,
        p2.dy,
      );
    }

    final aire = Path.from(ligne)
      ..lineTo(points.last.dx, bas)
      ..lineTo(points.first.dx, bas)
      ..close();
    canvas.drawPath(aire, Paint()..color = const Color(0xFFE1EDFD));
    canvas.drawPath(
      ligne,
      Paint()
        ..color = Couleurs.bleuMarque
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(CourbeAirePainter old) => old.serie != serie;
}

/// Histogramme du chiffre d'affaires par jour (initiales des jours) ; le dernier jour est mis en avant.
class CourbePainter extends CustomPainter {
  CourbePainter(this.serie);

  final List<JourVentes> serie;

  @override
  void paint(Canvas canvas, Size size) {
    if (serie.isEmpty) return;
    final max = serie.map((j) => j.chiffreAffaires).reduce((a, b) => a > b ? a : b);
    if (max == 0) return;
    const bas = 22.0;
    final haut = size.height - bas;
    final pas = size.width / serie.length;
    final largeur = (pas * 0.66).clamp(3.0, 48.0);
    final initiales = Langue.anglais ? 'MTWTFSS' : 'LMMJVSD';

    canvas.drawLine(Offset(0, haut), Offset(size.width, haut), Paint()..color = Couleurs.bordure..strokeWidth = 1);

    for (var i = 0; i < serie.length; i++) {
      final j = serie[i];
      final h = j.chiffreAffaires / max * (haut - 4);
      final x = pas * i + (pas - largeur) / 2;
      final dernier = i == serie.length - 1;
      final barre = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, haut - h, largeur, h < 2 && j.chiffreAffaires > 0 ? 2 : h),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      canvas.drawRRect(barre, Paint()..color = dernier ? Couleurs.bleuMarque : Couleurs.bleuGraphique);

      if (serie.length <= 7 || i % 5 == 0 || dernier) {
        final etiquette = serie.length <= 7 ? initiales[(j.date.weekday - 1) % 7] : '${j.date.day}/${j.date.month}';
        final tp = TextPainter(
          text: TextSpan(text: etiquette, style: const TextStyle(fontSize: 12, color: Couleurs.texteSecondaire, fontFamily: 'Poppins')),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x + largeur / 2 - tp.width / 2, haut + 6));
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
    return Card(
      key: const Key('carte-top-produits'),
      child: Padding(
        padding: const EdgeInsets.all(Espace.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t.dashboardMeilleurs(t.jours), style: texte.titleSmall),
            const SizedBox(height: Espace.s),
            for (var i = 0; i < t.topProduits.length; i++) ...[
              if (i > 0) const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Espace.s),
                child: Row(children: [
                  Expanded(child: Text(t.topProduits[i].designation, maxLines: 1, overflow: TextOverflow.ellipsis, style: texte.bodyLarge)),
                  Text(
                    '${formatQuantite(t.topProduits[i].quantite)} ${libelleUnite(context, t.topProduits[i].unite)}',
                    style: texte.titleSmall,
                  ),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
