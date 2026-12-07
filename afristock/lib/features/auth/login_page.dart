import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../abonnement/abonnement_models.dart';
import 'auth_controller.dart';
import 'widgets/auth_scaffold.dart';
import '../../core/langue.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifiant = TextEditingController();
  final _password = TextEditingController();
  bool _masque = true;
  bool _enCours = false;
  String? _erreur;

  /// Abonnement expiré : de quoi payer, joint au refus de connexion.
  InfosAbonnement? _renouvellement;
  String? _jetonRenouvellement;

  @override
  void dispose() {
    _identifiant.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
      _renouvellement = null;
      _jetonRenouvellement = null;
    });

    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(_identifiant.text, _password.text);
      // Le routeur redirige vers l'accueil dès que la session est ouverte.
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _erreur = e.message;
          _renouvellement = e.abonnementExpire ? InfosAbonnement.fromJson(e.donnees!['abonnement'] as Map<String, dynamic>) : null;
          _jetonRenouvellement = e.donnees?['jeton_renouvellement'] as String?;
        });
      }
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      titre: context.t.connexionTitre,
      pied: [
        Text(context.t.connexionPasDeCompte, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
        const SizedBox(height: Espace.m),
        OutlinedButton(
          key: const Key('lien-inscription'),
          onPressed: _enCours ? null : () => context.go('/inscription'),
          child: Text(context.t.boutonCreerEntreprise),
        ),
      ],
      enfants: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChampAvecEtiquette(
                etiquette: context.t.champIdentifiant,
                child: TextFormField(
                  key: const Key('identifiant'),
                  controller: _identifiant,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(hintText: context.t.connexionExemple),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? context.t.erreurIdentifiant : null,
                ),
              ),
              const SizedBox(height: 14),
              ChampAvecEtiquette(
                etiquette: context.t.champMotDePasse,
                child: TextFormField(
                  key: const Key('password'),
                  controller: _password,
                  obscureText: _masque,
                  autofillHints: const [AutofillHints.password],
                  onFieldSubmitted: (_) => _valider(),
                  decoration: InputDecoration(
                    suffixIcon: IconButton(
                      icon: Icon(_masque ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _masque = !_masque),
                    ),
                  ),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? context.t.erreurMotDePasse : null,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const Key('lien-mot-de-passe-oublie'),
                  onPressed: _enCours ? null : () => context.go('/mot-de-passe-oublie'),
                  style: TextButton.styleFrom(
                    foregroundColor: Couleurs.bleu,
                    visualDensity: VisualDensity.compact,
                    textStyle: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  child: Text(context.t.connexionMotDePasseOublie),
                ),
              ),
              const SizedBox(height: 4),
              if (_erreur != null) MessageErreur(_erreur!),
              if (_renouvellement != null) ...[
                FilledButton.icon(
                  key: const Key('bouton-renouveler'),
                  onPressed: () => context.push(
                    '/abonnement-expire',
                    extra: RenouvellementAbonnement(infos: _renouvellement!, jeton: _jetonRenouvellement ?? ''),
                  ),
                  icon: const Icon(Icons.workspace_premium_outlined),
                  label: Text(context.t.boutonRenouveler),
                ),
                const SizedBox(height: Espace.s),
              ],
              FilledButton(
                key: const Key('bouton-connexion'),
                onPressed: _enCours ? null : _valider,
                child: _enCours
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(context.t.boutonSeConnecter),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
