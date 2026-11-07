import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import '../../core/langue.dart';

/// Onglet « Réglages » : regroupe l'administration de l'entreprise. Chaque entrée n'apparaît
/// que si le rôle y a droit ; l'onglet lui-même est masqué quand il n'y en a aucune.
class ReglagesPage extends ConsumerWidget {
  const ReglagesPage({super.key});

  /// Vrai si l'utilisateur a au moins une entrée à voir dans les réglages.
  static bool accessible(bool Function(String) peut) =>
      peut('utilisateurs.gerer') || peut('parametres.gerer') || peut('produits.gerer');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).valueOrNull;
    bool peut(String p) => session?.peut(p) ?? false;

    final entrees = <Widget>[
      if (peut('utilisateurs.gerer'))
        _Entree(
          key: const Key('reglage-equipe'),
          icone: Icons.groups_outlined,
          titre: context.t.reglagesEquipe,
          sousTitre: context.t.reglagesEquipeSous,
          onTap: () => context.push('/equipe'),
        ),
      if (peut('parametres.gerer'))
        _Entree(
          key: const Key('reglage-parametres'),
          icone: Icons.store_outlined,
          titre: context.t.parametresTitre,
          sousTitre: context.t.reglagesParametresSous,
          couleur: Couleurs.succes,
          onTap: () => context.push('/parametres'),
        ),
      if (peut('produits.gerer'))
        _Entree(
          key: const Key('reglage-categories'),
          icone: Icons.category_outlined,
          titre: context.t.reglagesCategories,
          sousTitre: context.t.reglagesCategoriesSous,
          couleur: Couleurs.attention,
          onTap: () => context.push('/categories'),
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(context.t.navReglages)),
      body: ContenuCentre(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, Espace.xxl),
          children: [
            SectionTitre(context.t.reglagesGestion),
            for (final e in entrees) ...[e, const SizedBox(height: Espace.s)],
          ],
        ),
      ),
    );
  }
}

class _Entree extends StatelessWidget {
  const _Entree({
    super.key,
    required this.icone,
    required this.titre,
    required this.sousTitre,
    required this.onTap,
    this.couleur = Couleurs.bleu,
  });

  final IconData icone;
  final String titre;
  final String sousTitre;
  final Color couleur;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Espace.l),
          child: Row(
            children: [
              IconeTeintee(icone, couleur: couleur),
              const SizedBox(width: Espace.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titre, style: texte.titleSmall),
                    const SizedBox(height: 2),
                    Text(sousTitre, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Couleurs.texteDiscret),
            ],
          ),
        ),
      ),
    );
  }
}
