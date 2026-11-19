import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../../core/langue.dart';
import '../../../core/selecteur_langue.dart';

/// Cadre commun aux écrans de connexion et d'identifiants : logo empilé et slogan sur le fond bleuté,
/// puis le formulaire dans une carte blanche arrondie (maquette AfriStock).
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.titre, this.sousTitre, required this.enfants, this.pied});

  final String titre;
  final String? sousTitre;
  final List<Widget> enfants;

  /// Contenu sous la carte (lien vers l'inscription, par exemple).
  final List<Widget>? pied;

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Couleurs.fond,
      body: SafeArea(
        child: SingleChildScrollView(
          child: ContenuCentre(
            largeur: 460,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Espace.xl, Espace.s, Espace.xl, Espace.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Align(alignment: Alignment.centerRight, child: SelecteurLangue()),
                  LogoAfriStock(taille: 34, empile: true, slogan: context.t.authSlogan),
                  const SizedBox(height: Espace.xxl),
                  Container(
                    padding: const EdgeInsets.all(Espace.xl),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(Rayon.grand + 2),
                      boxShadow: const [BoxShadow(color: Color(0x140B2A5B), blurRadius: 18, offset: Offset(0, 6))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(titre, style: texte.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                        if (sousTitre != null) ...[
                          const SizedBox(height: Espace.xs),
                          Text(sousTitre!, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
                        ],
                        const SizedBox(height: Espace.l),
                        ...enfants,
                      ],
                    ),
                  ),
                  if (pied != null) ...[const SizedBox(height: Espace.l), ...pied!],
                ],
              ),
            ),
          ),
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
