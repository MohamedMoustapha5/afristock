import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/images.dart';
import '../../core/langue.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import '../auth/session.dart';
import '../hors_ligne/file_attente.dart';

/// Onglet « Plus » (maquette « Paramètres ») : carte de l'entreprise, entrées de gestion selon les droits,
/// abonnement, et déconnexion. Chaque entrée n'apparaît que si le rôle y a droit.
class ReglagesPage extends ConsumerWidget {
  const ReglagesPage({super.key});

  /// Vrai si l'utilisateur a au moins une entrée de gestion à voir.
  static bool accessible(bool Function(String) peut) =>
      peut('utilisateurs.gerer') || peut('parametres.gerer') || peut('produits.gerer');

  /// Des ventes faites hors ligne et pas encore envoyées restent sur l'appareil : on prévient avant de quitter.
  static Future<void> seDeconnecter(BuildContext context, WidgetRef ref) async {
    final enFile = ref.read(fileAttenteProvider).length;
    if (enFile > 0) {
      final confirme = await showDialog<bool>(
        context: context,
        // Cet écran est dans un onglet (navigateur imbriqué) : on ferme la boîte avec SON contexte, sinon on fermerait l'écran.
        builder: (dialogue) => AlertDialog(
          title: Text(context.t.deconnexionAttenteTitre),
          content: Text(context.t.deconnexionAttenteMessage(enFile)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogue, false), child: Text(context.t.communAnnuler)),
            FilledButton(
              key: const Key('confirmer-deconnexion'),
              onPressed: () => Navigator.pop(dialogue, true),
              child: Text(context.t.deconnexionAttenteConfirmer),
            ),
          ],
        ),
      );
      if (confirme != true) return;
    }
    await ref.read(authControllerProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).valueOrNull;
    bool peut(String p) => session?.peut(p) ?? false;
    final texte = Theme.of(context).textTheme;
    final langue = ref.watch(langueProvider);

    final gestion = <Widget>[
      if (peut('parametres.gerer'))
        _Entree(
          key: const Key('reglage-parametres'),
          titre: context.t.reglagesProfil,
          sousTitre: context.t.reglagesProfilSous,
          onTap: () => context.push('/parametres'),
        ),
      if (peut('utilisateurs.gerer'))
        _Entree(
          key: const Key('reglage-equipe'),
          titre: context.t.reglagesEquipeRoles,
          sousTitre: context.t.reglagesEquipeRolesSous,
          onTap: () => context.push('/equipe'),
        ),
      if (peut('parametres.gerer'))
        _Entree(
          key: const Key('reglage-taxes'),
          titre: context.t.reglagesTaxes,
          sousTitre: context.t.reglagesTaxesSous,
          onTap: () => context.push('/parametres'),
        ),
      _Entree(
        key: const Key('reglage-langue'),
        titre: context.t.reglagesLangue,
        sousTitre: 'FCFA · ${langue.languageCode == 'en' ? 'English' : 'Français'}',
        onTap: () => _choisirLangue(context, ref),
      ),
      if (peut('parametres.gerer'))
        _Entree(
          key: const Key('reglage-alertes'),
          titre: context.t.reglagesAlertes,
          sousTitre: context.t.reglagesAlertesSous,
          onTap: () => context.push('/parametres'),
        ),
      if (peut('produits.gerer'))
        _Entree(
          key: const Key('reglage-categories'),
          titre: context.t.reglagesCategories,
          sousTitre: context.t.reglagesCategoriesSous,
          onTap: () => context.push('/categories'),
        ),
      if (peut('ventes.voir') || peut('ventes.creer'))
        _Entree(
          key: const Key('reglage-cloture'),
          titre: context.t.reglagesCloture,
          sousTitre: context.t.reglagesClotureSous,
          onTap: () => context.push('/rapports?onglet=cloture'),
        ),
      if (peut('rapports.voir'))
        _Entree(
          key: const Key('reglage-rapports'),
          titre: context.t.homeRapportsTitre,
          sousTitre: context.t.homeRapportsSous,
          onTap: () => context.push('/rapports'),
        ),
    ];

    final compte = <Widget>[
      _Entree(
        key: const Key('reglage-abonnement'),
        titre: context.t.reglagesAbonnement,
        sousTitre: context.t.reglagesAbonnementSous,
        onTap: () => _voirAbonnement(context, session),
      ),
      if (peut('utilisateurs.gerer'))
        _Entree(
          key: const Key('reglage-journal'),
          titre: context.t.reglagesJournal,
          sousTitre: context.t.reglagesJournalSous,
          onTap: () => context.push('/journal'),
        ),
      if (peut('rapports.voir'))
        _Entree(
          key: const Key('reglage-export'),
          titre: context.t.reglagesSauvegarde,
          sousTitre: context.t.reglagesSauvegardeSous,
          onTap: () => context.push('/rapports'),
        ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ContenuCentre(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Espace.l, Espace.l, Espace.l, Espace.xxl),
            children: [
              Text(context.t.reglagesTitre, style: texte.headlineSmall?.copyWith(fontSize: 24, color: Couleurs.nuit)),
              const SizedBox(height: Espace.l),
              if (session != null) _CarteEntreprise(session: session),
              const SizedBox(height: Espace.m),
              _Groupe(gestion),
              const SizedBox(height: Espace.m),
              _Groupe(compte),
              const SizedBox(height: Espace.l),
              OutlinedButton(
                key: const Key('bouton-deconnexion'),
                onPressed: () => seDeconnecter(context, ref),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Couleurs.danger,
                  side: const BorderSide(color: Color(0xFFF3AEB0)),
                ),
                child: Text(context.t.homeSeDeconnecter),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _choisirLangue(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      builder: (feuille) => SafeArea(
        child: Consumer(builder: (context, ref, _) {
          final courante = ref.watch(langueProvider);
          return Column(mainAxisSize: MainAxisSize.min, children: [
            for (final l in languesSupportees)
              ListTile(
                key: Key('langue-${l.languageCode}'),
                title: Text(l.languageCode == 'en' ? 'English' : 'Français'),
                trailing: l.languageCode == courante.languageCode ? const Icon(Icons.check_rounded, color: Couleurs.bleu) : null,
                onTap: () {
                  ref.read(langueProvider.notifier).choisir(l);
                  Navigator.pop(feuille);
                },
              ),
          ]);
        }),
      ),
    );
  }

  void _voirAbonnement(BuildContext context, Session? session) {
    final jours = session?.joursRestants();
    showDialog<void>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: Text(session?.abonnementPlan ?? context.t.homeAucunAbonnement),
        content: Text(
          jours == null
              ? context.t.homeStatut(session?.abonnementStatut ?? '—')
              : jours <= 0
                  ? context.t.homeSeTermineAujourdhui
                  : context.t.homeEncoreJours(jours),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogue), child: Text(context.t.communFermer))],
      ),
    );
  }
}

/// Carte du haut : logo, nom, adresse et statut de l'abonnement.
class _CarteEntreprise extends StatelessWidget {
  const _CarteEntreprise({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final essai = session.abonnementStatut == 'essai';
    const vide = SizedBox(
      width: 60,
      height: 60,
      child: DecoratedBox(
        decoration: BoxDecoration(color: Couleurs.bleuClair, borderRadius: BorderRadius.all(Radius.circular(Rayon.moyen))),
        child: Center(child: MarqueAfriStock(taille: 30)),
      ),
    );
    return Card(
      key: const Key('carte-entreprise'),
      child: Padding(
        padding: const EdgeInsets.all(Espace.l),
        child: Row(children: [
          ImageApi(adresse: session.logoUrl, taille: 60, ajuste: BoxFit.contain, repli: vide),
          const SizedBox(width: Espace.m),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(session.entrepriseNom, style: texte.titleMedium),
              if ((session.entrepriseAdresse ?? '').isNotEmpty)
                Text(session.entrepriseAdresse!, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
            ]),
          ),
          const SizedBox(width: Espace.s),
          Pastille(essai ? context.t.reglagesEssaiGratuit : context.t.homeActif, couleur: Couleurs.succes, fond: Couleurs.succesClair),
        ]),
      ),
    );
  }
}

/// Carte blanche qui regroupe des lignes séparées par un filet.
class _Groupe extends StatelessWidget {
  const _Groupe(this.lignes);

  final List<Widget> lignes;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < lignes.length; i++) ...[
            if (i > 0) const Divider(indent: Espace.l, endIndent: Espace.l),
            lignes[i],
          ],
        ]),
      );
}

class _Entree extends StatelessWidget {
  const _Entree({super.key, required this.titre, required this.sousTitre, required this.onTap});

  final String titre;
  final String sousTitre;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: 14),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titre, style: texte.titleSmall?.copyWith(fontSize: 15)),
              const SizedBox(height: 2),
              Text(sousTitre, style: texte.bodySmall?.copyWith(color: Couleurs.texteSecondaire)),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: Couleurs.texteSecondaire),
        ]),
      ),
    );
  }
}
