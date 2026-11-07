import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../models.dart';
import '../../../core/langue.dart';

/// Pastille « Stock bas » / « Rupture » ; rien si le stock est normal.
class EtatBadge extends StatelessWidget {
  const EtatBadge(this.etat, {super.key});

  final EtatStock etat;

  static Color couleur(EtatStock etat) => switch (etat) {
        EtatStock.ok => Couleurs.succes,
        EtatStock.bas => Couleurs.attention,
        EtatStock.rupture => Couleurs.danger,
      };

  @override
  Widget build(BuildContext context) {
    if (etat == EtatStock.ok) return const SizedBox.shrink();
    return Pastille(etat == EtatStock.bas ? context.t.etatStockBas : context.t.etatRupture, couleur: couleur(etat));
  }
}
