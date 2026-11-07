import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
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
    });

    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(_identifiant.text, _password.text);
      // Le routeur redirige vers l'accueil dès que la session est ouverte.
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      titre: context.t.connexionTitre,
      sousTitre: context.t.connexionSousTitre,
      enfants: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('identifiant'),
                controller: _identifiant,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.t.champIdentifiant,
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? context.t.erreurIdentifiant : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('password'),
                controller: _password,
                obscureText: _masque,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _valider(),
                decoration: InputDecoration(
                  labelText: context.t.champMotDePasse,
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_masque ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _masque = !_masque),
                  ),
                ),
                validator: (v) =>
                    (v == null || v.isEmpty) ? context.t.erreurMotDePasse : null,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const Key('lien-mot-de-passe-oublie'),
                  onPressed: _enCours ? null : () => context.go('/mot-de-passe-oublie'),
                  child: Text(context.t.connexionMotDePasseOublie),
                ),
              ),
              if (_erreur != null) MessageErreur(_erreur!),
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
              const SizedBox(height: 12),
              TextButton(
                onPressed: _enCours ? null : () => context.go('/inscription'),
                child: Text(context.t.boutonCreerEntreprise),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
