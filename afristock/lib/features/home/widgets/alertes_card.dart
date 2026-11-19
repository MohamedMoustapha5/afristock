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
          return _Bandeau(
            key: const Key('carte-stock-ok'),
            icone: Icons.check_circle_outline_rounded,
            texte: context.t.alertesStockOk,
            fond: Couleurs.succesClair,
            couleur: Couleurs.succes,
          );
        }
        final danger = a.ruptures > 0;
        return _Bandeau(
          key: const Key('carte-alertes'),
          icone: Icons.warning_amber_rounded,
          texte: context.t.alertesSousSeuil(a.total),
          fond: danger ? Couleurs.dangerClair : Couleurs.attentionClair,
          couleur: danger ? Couleurs.danger : Couleurs.attention,
          onTap: onVoir,
        );
      },
    );
  }
}

/// Bandeau d'information coloré (alerte de stock) de l'accueil.
class _Bandeau extends StatelessWidget {
  const _Bandeau({super.key, required this.icone, required this.texte, required this.fond, required this.couleur, this.onTap});

  final IconData icone;
  final String texte;
  final Color fond;
  final Color couleur;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: fond,
        borderRadius: BorderRadius.circular(Rayon.grand),
        child: InkWell(
          borderRadius: BorderRadius.circular(Rayon.grand),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: 16),
            child: Row(children: [
              Icon(icone, color: couleur, size: 26),
              const SizedBox(width: Espace.m),
              Expanded(child: Text(texte, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: couleur, fontWeight: FontWeight.w500))),
            ]),
          ),
        ),
      );
}
