import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../stock/stock_providers.dart';
import '../../../core/langue.dart';

/// Résumé des alertes de stock (DAS-03, STK-07) : ruptures et stocks bas.
/// Une carte d'alerte ne doit jamais bloquer l'accueil : en cas d'échec elle propose de réessayer.
class AlertesCard extends ConsumerWidget {
  const AlertesCard({super.key, required this.onVoir});

  final VoidCallback onVoir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertes = ref.watch(alertesProvider);
    final texte = Theme.of(context).textTheme;

    return alertes.when(
      loading: () => Card(
        child: Padding(
          padding: const EdgeInsets.all(Espace.l),
          child: Row(children: [
            const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
            const SizedBox(width: Espace.m),
            Text(context.t.alertesVerification),
          ]),
        ),
      ),
      error: (_, _) => Card(
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Row(children: [
            const IconeTeintee(Icons.cloud_off_rounded, couleur: Couleurs.texteSecondaire),
            const SizedBox(width: Espace.m),
            Expanded(child: Text(context.t.alertesIndisponibles, style: texte.titleSmall)),
            TextButton(onPressed: () => ref.invalidate(alertesProvider), child: Text(context.t.communReessayer)),
          ]),
        ),
      ),
      data: (a) {
        if (a.total == 0) {
          return Card(
            key: const Key('carte-stock-ok'),
            child: Padding(
              padding: const EdgeInsets.all(Espace.l),
              child: Row(children: [
                const IconeTeintee(Icons.check_circle_outline_rounded, couleur: Couleurs.succes),
                const SizedBox(width: Espace.m),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(context.t.alertesStockOk, style: texte.titleMedium),
                    Text(context.t.alertesAucune,
                        style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
                  ]),
                ),
              ]),
            ),
          );
        }

        final danger = a.ruptures > 0;
        final couleur = danger ? Couleurs.danger : Couleurs.attention;

        return Card(
          key: const Key('carte-alertes'),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Rayon.grand),
            side: BorderSide(color: couleur.withValues(alpha: 0.35)),
          ),
          child: InkWell(
            onTap: onVoir,
            child: Padding(
              padding: const EdgeInsets.all(Espace.l),
              child: Row(children: [
                IconeTeintee(Icons.warning_amber_rounded, couleur: couleur),
                const SizedBox(width: Espace.m),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(context.t.alertesASurveiller(a.total), style: texte.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (a.ruptures > 0) context.t.alertesEnRupture(a.ruptures),
                        if (a.bas > 0) context.t.alertesStockBas(a.bas),
                      ].join(' · '),
                      style: texte.bodyMedium?.copyWith(color: couleur, fontWeight: FontWeight.w500),
                    ),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: Couleurs.texteDiscret),
              ]),
            ),
          ),
        );
      },
    );
  }
}
