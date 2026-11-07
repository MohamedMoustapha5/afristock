import 'package:flutter/material.dart';

import 'theme.dart';
import '../core/langue.dart';

/// Contenu centré et plafonné en largeur : propre sur navigateur, inchangé sur téléphone.
class ContenuCentre extends StatelessWidget {
  const ContenuCentre({super.key, required this.child, this.largeur = largeurContenuMax, this.hauteurAuContenu = false});

  final Widget child;
  final double largeur;

  /// À activer dans une barre du bas ou du haut : sans cela, le centrage s'étire sur toute la hauteur
  /// disponible et la barre écrase le reste de l'écran.
  final bool hauteurAuContenu;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        heightFactor: hauteurAuContenu ? 1 : null,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: largeur), child: child),
      );
}

/// Logo AfriStock : pastille dégradée + nom en deux couleurs.
class LogoAfriStock extends StatelessWidget {
  const LogoAfriStock({super.key, this.taille = 28, this.surFondSombre = false});

  final double taille;
  final bool surFondSombre;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: taille * 1.5,
          height: taille * 1.5,
          decoration: BoxDecoration(
            color: surFondSombre ? Colors.white.withValues(alpha: 0.16) : Couleurs.bleu,
            borderRadius: BorderRadius.circular(taille * 0.45),
            border: surFondSombre ? Border.all(color: Colors.white.withValues(alpha: 0.28)) : null,
          ),
          child: Icon(Icons.trending_up_rounded, color: Colors.white, size: taille * 0.95),
        ),
        SizedBox(width: taille * 0.4),
        Text.rich(
          TextSpan(children: [
            TextSpan(text: 'Afri', style: TextStyle(color: surFondSombre ? Colors.white : Couleurs.nuit)),
            TextSpan(text: 'Stock', style: TextStyle(color: surFondSombre ? const Color(0xFF7DB8FF) : Couleurs.bleu)),
          ]),
          style: TextStyle(fontSize: taille, fontWeight: FontWeight.w700, letterSpacing: -0.4),
        ),
      ],
    );
  }
}

/// Icône dans un carré teinté : repère visuel des listes et des cartes.
class IconeTeintee extends StatelessWidget {
  const IconeTeintee(this.icone, {super.key, this.couleur = Couleurs.bleu, this.fond, this.taille = 44});

  final IconData icone;
  final Color couleur;
  final Color? fond;
  final double taille;

  @override
  Widget build(BuildContext context) => Container(
        width: taille,
        height: taille,
        decoration: BoxDecoration(
          color: fond ?? couleur.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(taille * 0.3),
        ),
        child: Icon(icone, color: couleur, size: taille * 0.5),
      );
}

/// Titre de section au-dessus d'un groupe de cartes.
class SectionTitre extends StatelessWidget {
  const SectionTitre(this.texte, {super.key, this.action});

  final String texte;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Espace.s, top: Espace.xs),
        child: Row(
          children: [
            Expanded(
              child: Text(
                texte.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Couleurs.texteSecondaire,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
              ),
            ),
            ?action,
          ],
        ),
      );
}

/// État vide : grande icône, message et action facultative.
class EtatVide extends StatelessWidget {
  const EtatVide({super.key, required this.icone, required this.titre, this.message, this.action});

  final IconData icone;
  final String titre;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Espace.xl, vertical: 56),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(color: Couleurs.bleuClair, shape: BoxShape.circle),
              child: Icon(icone, size: 38, color: Couleurs.bleu),
            ),
            const SizedBox(height: Espace.l),
            Text(titre, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            if (message != null) ...[
              const SizedBox(height: Espace.xs),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Couleurs.texteSecondaire),
              ),
            ],
            if (action != null) ...[const SizedBox(height: Espace.l), action!],
          ],
        ),
      );
}

/// Écran d'erreur réseau / chargement avec bouton Réessayer.
class EtatErreur extends StatelessWidget {
  const EtatErreur({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: EtatVide(
          icone: Icons.cloud_off_rounded,
          titre: context.t.erreurConnexionTitre,
          message: message,
          action: OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(160, 48)),
            onPressed: onRetry,
            child: Text(context.t.communReessayer),
          ),
        ),
      );
}

/// Pastille de texte colorée (statuts, rôles).
class Pastille extends StatelessWidget {
  const Pastille(this.texte, {super.key, required this.couleur, this.fond, this.icone});

  final String texte;
  final Color couleur;
  final Color? fond;
  final IconData? icone;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: fond ?? couleur.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icone != null) ...[Icon(icone, size: 13, color: couleur), const SizedBox(width: 4)],
            Text(texte, style: TextStyle(color: couleur, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
