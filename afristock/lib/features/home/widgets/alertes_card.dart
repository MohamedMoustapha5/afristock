import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../stock/stock_providers.dart';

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
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(Espace.l),
          child: Row(children: [
            SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
            SizedBox(width: Espace.m),
            Text('Vérification du stock…'),
          ]),
        ),
      ),
      error: (_, _) => Card(
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Row(children: [
            const IconeTeintee(Icons.cloud_off_rounded, couleur: Couleurs.texteSecondaire),
            const SizedBox(width: Espace.m),
            Expanded(child: Text('Alertes de stock indisponibles', style: texte.titleSmall)),
            TextButton(onPressed: () => ref.invalidate(alertesProvider), child: const Text('Réessayer')),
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
                    Text('Stock en ordre', style: texte.titleMedium),
                    Text('Aucun produit en rupture ou sous le seuil.',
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
                    Text('${a.total} produit${a.total > 1 ? 's' : ''} à surveiller', style: texte.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (a.ruptures > 0) '${a.ruptures} en rupture',
                        if (a.bas > 0) '${a.bas} stock bas',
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
