import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../../core/langue.dart';
import '../../../core/selecteur_langue.dart';

/// Cadre commun aux écrans de connexion et d'inscription : en-tête dégradé avec le logo,
/// puis le formulaire dans une carte qui chevauche l'en-tête.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.titre, this.sousTitre, required this.enfants});

  final String titre;
  final String? sousTitre;
  final List<Widget> enfants;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Couleurs.fond,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Stack(children: [
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: Couleurs.degrade,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Espace.xl, 40, Espace.xl, 84),
                  child: Column(
                    children: [
                      const LogoAfriStock(taille: 30, surFondSombre: true),
                      const SizedBox(height: Espace.m),
                      Text(
                        context.t.authSlogan,
                        textAlign: TextAlign.center,
                        style: texte.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.78)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Positioned(top: 0, right: 4, child: SafeArea(child: SelecteurLangue(surFondSombre: true))),
            ]),
            Transform.translate(
              offset: const Offset(0, -56),
              child: ContenuCentre(
                largeur: 460,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Espace.l),
                  child: Container(
                    padding: const EdgeInsets.all(Espace.xl),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(Rayon.grand + 4),
                      border: Border.all(color: Couleurs.bordure),
                      boxShadow: [
                        BoxShadow(
                          color: Couleurs.nuit.withValues(alpha: 0.10),
                          blurRadius: 30,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(titre, style: texte.headlineSmall),
                        if (sousTitre != null) ...[
                          const SizedBox(height: Espace.xs),
                          Text(sousTitre!, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
                        ],
                        const SizedBox(height: Espace.xl),
                        ...enfants,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bandeau d'erreur affiché au-dessus du bouton.
class MessageErreur extends StatelessWidget {
  const MessageErreur(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: Espace.l),
      padding: const EdgeInsets.all(Espace.m),
      decoration: BoxDecoration(
        color: Couleurs.dangerClair,
        borderRadius: BorderRadius.circular(Rayon.moyen),
        border: Border.all(color: Couleurs.danger.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: Couleurs.danger, size: 20),
          const SizedBox(width: Espace.s),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Couleurs.danger, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
