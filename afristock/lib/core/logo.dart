import 'package:flutter/material.dart';

import 'theme.dart';

/// Pictogramme AfriStock (trois barres + flèche de croissance), dessiné en vectoriel
/// d'après le logo de la charte : net à toutes les tailles, sans fichier image.
class MarqueAfriStock extends StatelessWidget {
  const MarqueAfriStock({super.key, this.taille = 48, this.monochrome});

  /// Largeur du pictogramme (la hauteur suit le rapport du logo).
  final double taille;

  /// Si renseigné, tout le pictogramme est dessiné d'une seule couleur (fond sombre, filigrane).
  final Color? monochrome;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: taille,
        height: taille * _rapport,
        child: CustomPaint(painter: _MarquePainter(monochrome)),
      );

  static const _rapport = 0.9;
}

class _MarquePainter extends CustomPainter {
  _MarquePainter(this.mono);

  final Color? mono;

  @override
  void paint(Canvas canvas, Size size) {
    // Dessin sur une grille de 100 x 90, mise à l'échelle.
    final k = size.width / 100;
    canvas.scale(k);

    final bleu = Paint()..color = mono ?? Couleurs.bleuMarque;
    final nuit = Paint()..color = mono ?? Couleurs.nuitMarque;

    RRect barre(double x, double haut) =>
        RRect.fromRectAndRadius(Rect.fromLTRB(x, haut, x + 21, 90), const Radius.circular(5));

    canvas.drawRRect(barre(2, 58), bleu);
    canvas.drawRRect(barre(33, 42), nuit);
    canvas.drawRRect(barre(64, 24), nuit);

    // Flèche : courbe montante puis pointe triangulaire.
    final trait = Paint()
      ..color = mono ?? Couleurs.bleuMarque
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final chemin = Path()
      ..moveTo(4, 45)
      ..cubicTo(26, 41, 48, 28, 78, 13);
    canvas.drawPath(chemin, trait);

    final pointe = Path()
      ..moveTo(99, 1)
      ..lineTo(70, 4)
      ..lineTo(88, 25)
      ..close();
    canvas.drawPath(pointe, bleu);
  }

  @override
  bool shouldRepaint(_MarquePainter old) => old.mono != mono;
}

/// Logo complet : pictogramme + « AfriStock » en deux couleurs, avec le slogan en option.
/// `empile` place le pictogramme au-dessus du nom (écran de connexion), sinon côte à côte.
class LogoAfriStock extends StatelessWidget {
  const LogoAfriStock({
    super.key,
    this.taille = 28,
    this.surFondSombre = false,
    this.empile = false,
    this.slogan,
  });

  /// Taille du texte du nom ; le pictogramme en dérive.
  final double taille;
  final bool surFondSombre;
  final bool empile;
  final String? slogan;

  @override
  Widget build(BuildContext context) {
    final nom = Text.rich(
      TextSpan(children: [
        TextSpan(text: 'Afri', style: TextStyle(color: surFondSombre ? Colors.white : Couleurs.nuitMarque)),
        TextSpan(text: 'Stock', style: TextStyle(color: surFondSombre ? const Color(0xFF7DB8FF) : Couleurs.bleuMarque)),
      ]),
      style: TextStyle(fontSize: taille, fontWeight: FontWeight.w700, letterSpacing: -taille * 0.02, height: 1.1),
    );
    final marque = MarqueAfriStock(
      taille: empile ? taille * 1.5 : taille * 1.25,
      monochrome: surFondSombre ? Colors.white : null,
    );

    final bloc = empile
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            marque,
            SizedBox(height: taille * 0.45),
            nom,
            if (slogan != null) ...[
              const SizedBox(height: Espace.xs),
              Text(slogan!, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
            ],
          ])
        : Row(mainAxisSize: MainAxisSize.min, children: [marque, SizedBox(width: taille * 0.35), nom]);
    return bloc;
  }
}
