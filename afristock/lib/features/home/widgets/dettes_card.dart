import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../clients/clients_repository.dart';

/// Ce que les clients doivent à l'entreprise (CLI-03). Comme les alertes, elle ne bloque jamais l'accueil.
class DettesCard extends ConsumerWidget {
  const DettesCard({super.key, required this.onVoir});

  final VoidCallback onVoir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resume = ref.watch(resumeDettesProvider);
    final texte = Theme.of(context).textTheme;

    return resume.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (r) {
        if (r.totalDu == 0) return const SizedBox.shrink(); // rien à recouvrer : pas de bruit sur l'accueil
        return Card(
          key: const Key('carte-dettes'),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onVoir,
            child: Padding(
              padding: const EdgeInsets.all(Espace.l),
              child: Row(children: [
                const IconeTeintee(Icons.account_balance_wallet_outlined, couleur: Couleurs.attention),
                const SizedBox(width: Espace.m),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('À recevoir : ${formatFcfa(r.totalDu)}', style: texte.titleMedium),
                    Text(
                      '${r.nombreDebiteurs} client${r.nombreDebiteurs > 1 ? 's' : ''} vous doi${r.nombreDebiteurs > 1 ? 'vent' : 't'} de l\'argent',
                      style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire),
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
