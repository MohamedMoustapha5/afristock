import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../auth/widgets/auth_scaffold.dart' show MessageErreur;
import 'equipe_models.dart';
import 'equipe_repository.dart';
import '../../core/langue.dart';

/// Création (`employe == null`) ou modification d'un employé.
/// Le propriétaire n'est modifiable que pour son nom et son mot de passe.
class EmployeFormPage extends ConsumerStatefulWidget {
  const EmployeFormPage({super.key, this.employe});

  final Employe? employe;

  @override
  ConsumerState<EmployeFormPage> createState() => _EmployeFormPageState();
}

class _EmployeFormPageState extends ConsumerState<EmployeFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.employe?.nom);
  final _identifiant = TextEditingController();
  final _password = TextEditingController();
  late String _role = widget.employe?.roleCode ?? rolesAttribuables.first.$1;
  late bool _actif = widget.employe?.actif ?? true;
  bool _masque = true;
  bool _enCours = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  bool get _modification => widget.employe != null;
  bool get _proprietaire => widget.employe?.estProprietaire ?? false;

  @override
  void dispose() {
    _nom.dispose();
    _identifiant.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    setState(() => _erreursChamps = {});
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });

    try {
      final repo = ref.read(equipeRepositoryProvider);
      if (_modification) {
        final e = widget.employe!;
        await repo.modifier(
          e.id,
          nom: _nom.text.trim() == e.nom ? null : _nom.text.trim(),
          role: _proprietaire || _role == e.roleCode ? null : _role,
          actif: _proprietaire || _actif == e.actif ? null : _actif,
          password: _password.text.isEmpty ? null : _password.text,
        );
      } else {
        await repo.creer(
          nom: _nom.text.trim(),
          identifiant: _identifiant.text.trim(),
          password: _password.text,
          role: _role,
        );
      }
      ref.invalidate(employesProvider);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      const champs = {'nom', 'email', 'telephone', 'password'};
      setState(() {
        _erreursChamps = e.fieldErrors;
        // Les erreurs qui ne correspondent à aucun champ (rôle, statut, limite du plan) vont dans le bandeau.
        final autres = e.fieldErrors.entries.where((x) => !champs.contains(x.key)).map((x) => x.value);
        _erreur = e.fieldErrors.isEmpty ? e.message : (autres.isEmpty ? null : autres.join('\n'));
      });
      _formKey.currentState!.validate();
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_modification ? context.t.equipeModifierNom(widget.employe!.nom) : context.t.equipeNouvelEmploye)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                key: const Key('champ-nom-employe'),
                controller: _nom,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: context.t.communNom),
                validator: (v) => (v == null || v.trim().isEmpty) ? context.t.communObligatoire : _erreursChamps['nom'],
              ),
              if (!_modification) ...[
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('champ-identifiant-employe'),
                  controller: _identifiant,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: context.t.champIdentifiant,
                    helperText: context.t.equipeIdentifiantAide,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? context.t.communObligatoire
                      : _erreursChamps['email'] ?? _erreursChamps['telephone'],
                ),
              ] else if (widget.employe!.contact.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(context.t.equipeIdentifiantLigne(widget.employe!.contact), style: TextStyle(color: Colors.grey.shade700)),
                ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('champ-mot-de-passe-employe'),
                controller: _password,
                obscureText: _masque,
                decoration: InputDecoration(
                  labelText: _modification ? context.t.equipeNouveauMdp : context.t.champMotDePasse8,
                  suffixIcon: IconButton(
                    icon: Icon(_masque ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _masque = !_masque),
                  ),
                ),
                validator: (v) {
                  if (_modification && (v == null || v.isEmpty)) return null;
                  if (v == null || v.length < 8) return context.t.erreurMotDePasse8;
                  return _erreursChamps['password'];
                },
              ),
              if (!_proprietaire) ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: const Key('champ-role-employe'),
                  initialValue: _role,
                  decoration: InputDecoration(labelText: context.t.equipeRole),
                  items: [for (final (code, nom) in rolesAttribuables) DropdownMenuItem(value: code, child: Text(libelleRole(context, code, nom)))],
                  onChanged: (v) => setState(() => _role = v ?? _role),
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(context.t.equipeRoleFixe(libelleRole(context, widget.employe!.roleCode, widget.employe!.roleNom)), style: TextStyle(color: Colors.grey.shade700)),
                ),
              if (_modification && !_proprietaire) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('interrupteur-actif'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.t.equipeCompteActif),
                  subtitle: Text(_actif ? context.t.equipePeutSeConnecter : context.t.equipeNePeutPlus),
                  value: _actif,
                  onChanged: (v) => setState(() => _actif = v),
                ),
              ],
              const SizedBox(height: 20),
              if (_erreur != null) MessageErreur(_erreur!),
              FilledButton(
                key: const Key('bouton-enregistrer-employe'),
                onPressed: _enCours ? null : _enregistrer,
                child: _enCours
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(_modification ? context.t.communEnregistrer : context.t.equipeCreer),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
