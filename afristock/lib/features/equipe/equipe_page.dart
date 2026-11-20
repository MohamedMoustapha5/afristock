import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'employe_form_page.dart';
import 'equipe_models.dart';
import 'equipe_repository.dart';
import '../../core/langue.dart';

/// Liste de l'équipe (UTI-04). Réservée au propriétaire (`utilisateurs.gerer`).
class EquipePage extends ConsumerWidget {
  const EquipePage({super.key});

  Future<void> _ouvrir(BuildContext context, {Employe? employe}) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => EmployeFormPage(employe: employe)),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employes = ref.watch(employesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(context.t.reglagesEquipe)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null, // plusieurs boutons dans les onglets : pas d'étiquette d'animation commune
        key: const Key('bouton-nouvel-employe'),
        onPressed: () => _ouvrir(context),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(context.t.equipeBoutonEmploye),
      ),
      body: ContenuCentre(
        child: employes.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EtatErreur(
            message: e is ApiException ? e.message : context.t.communChargementImpossible,
            onRetry: () => ref.invalidate(employesProvider),
          ),
          data: (liste) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(employesProvider);
              await ref.read(employesProvider.future);
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, 96),
              itemCount: liste.length,
              separatorBuilder: (_, _) => const SizedBox(height: Espace.s),
              itemBuilder: (context, i) => _CarteEmploye(liste[i], onTap: () => _ouvrir(context, employe: liste[i])),
            ),
          ),
        ),
      ),
    );
  }
}

class _CarteEmploye extends StatelessWidget {
  const _CarteEmploye(this.employe, {required this.onTap});

  final Employe employe;
  final VoidCallback onTap;

  static Color _couleurRole(String code) => switch (code) {
        'proprietaire' => Couleurs.nuit,
        'vendeur' => Couleurs.bleu,
        'magasinier' => Couleurs.attention,
        _ => Couleurs.succes,
      };

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final e = employe;
    final c = e.actif ? _couleurRole(e.roleCode) : Couleurs.texteDiscret;

    return Card(
      key: Key('employe-${e.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: c.withValues(alpha: 0.13),
                child: Text(
                  e.nom.isEmpty ? '?' : e.nom.characters.first.toUpperCase(),
                  style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 17),
                ),
              ),
              const SizedBox(width: Espace.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.nom,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: texte.titleSmall?.copyWith(color: e.actif ? null : Couleurs.texteDiscret)),
                    const SizedBox(height: 2),
                    Text(
                      [libelleRole(context, e.roleCode, e.roleNom), if (e.contact.isNotEmpty) e.contact].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire),
                    ),
                  ],
                ),
              ),
              if (!e.actif) Pastille(context.t.equipeDesactive, couleur: Couleurs.texteSecondaire),
              const Icon(Icons.chevron_right_rounded, color: Couleurs.texteDiscret),
            ],
          ),
        ),
      ),
    );
  }
}
