import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'langue.dart';
import 'theme.dart';

/// Menu de choix de la langue (français / anglais). Les noms des langues restent dans leur propre langue.
class SelecteurLangue extends ConsumerWidget {
  const SelecteurLangue({super.key, this.surFondSombre = false});

  final bool surFondSombre;

  static const _noms = {'fr': 'Français', 'en': 'English'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courante = ref.watch(langueProvider);

    return PopupMenuButton<Locale>(
      key: const Key('selecteur-langue'),
      tooltip: context.t.langueTitre,
      icon: Icon(Icons.translate_rounded, color: surFondSombre ? Colors.white : Couleurs.texteSecondaire),
      onSelected: (l) => ref.read(langueProvider.notifier).choisir(l),
      itemBuilder: (_) => [
        for (final l in languesSupportees)
          PopupMenuItem(
            value: l,
            key: Key('langue-${l.languageCode}'),
            child: Row(children: [
              SizedBox(
                width: 24,
                child: l.languageCode == courante.languageCode ? const Icon(Icons.check_rounded, size: 18, color: Couleurs.bleu) : null,
              ),
              Text(_noms[l.languageCode] ?? l.languageCode),
            ]),
          ),
      ],
    );
  }
}
