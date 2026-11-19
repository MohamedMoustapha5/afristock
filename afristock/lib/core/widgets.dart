import 'package:flutter/material.dart';

import 'theme.dart';
export 'logo.dart';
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

/// Champ de formulaire avec son étiquette au-dessus (style de la maquette), plutôt qu'à l'intérieur.
class ChampAvecEtiquette extends StatelessWidget {
  const ChampAvecEtiquette({super.key, required this.etiquette, required this.child});

  final String etiquette;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6, left: 2),
            child: Text(etiquette,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Couleurs.texteSecondaire, fontWeight: FontWeight.w500)),
          ),
          child,
        ],
      );
}

/// Pictogramme « Ventes » de la barre de navigation : trois barres verticales fines (maquette).
class IconeBarres extends StatelessWidget {
  const IconeBarres({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final taille = theme.size ?? 24;
    return SizedBox(
      width: taille,
      height: taille,
      child: CustomPaint(painter: _BarresPainter(theme.color ?? Couleurs.texteSecondaire)),
    );
  }
}

class _BarresPainter extends CustomPainter {
  _BarresPainter(this.couleur);

  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width * 0.085;
    // Trois barres de hauteurs différentes, alignées sur une base commune.
    final base = size.height * 0.85;
    for (final (x, h) in [(0.22, 0.38), (0.5, 0.70), (0.78, 0.52)]) {
      canvas.drawLine(Offset(size.width * x, base), Offset(size.width * x, base - size.height * h), p);
    }
  }

  @override
  bool shouldRepaint(_BarresPainter old) => old.couleur != couleur;
}
