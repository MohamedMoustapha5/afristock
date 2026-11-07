import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../auth/widgets/auth_scaffold.dart' show MessageErreur;
import '../ventes/ventes_models.dart';
import 'clients_repository.dart';
import '../../core/langue.dart';

/// Création (`client == null`) ou modification d'un client (CLI-01). Retourne le client enregistré.
class ClientFormPage extends ConsumerStatefulWidget {
  const ClientFormPage({super.key, this.client});

  final Client? client;

  @override
  ConsumerState<ClientFormPage> createState() => _ClientFormPageState();
}

class _ClientFormPageState extends ConsumerState<ClientFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.client?.nom);
  late final _telephone = TextEditingController(text: widget.client?.telephone);
  late final _adresse = TextEditingController(text: widget.client?.adresse);
  bool _enCours = false;
  String? _erreur;
  Map<String, String> _erreursChamps = {};

  bool get _modification => widget.client != null;

  @override
  void dispose() {
    _nom.dispose();
    _telephone.dispose();
    _adresse.dispose();
    super.dispose();
  }

  String? _texte(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _enregistrer() async {
    setState(() => _erreursChamps = {});
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });

    try {
      final repo = ref.read(clientsRepositoryProvider);
      final client = _modification
          ? await repo.modifier(widget.client!.id, nom: _nom.text.trim(), telephone: _texte(_telephone), adresse: _texte(_adresse))
          : await repo.creer(nom: _nom.text.trim(), telephone: _texte(_telephone), adresse: _texte(_adresse));
      actualiserClients(ref, clientId: client.id);
      if (mounted) Navigator.of(context).pop(client);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreursChamps = e.fieldErrors;
        _erreur = e.fieldErrors.isEmpty ? e.message : null;
      });
      _formKey.currentState!.validate();
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_modification ? context.t.clientModifier : context.t.clientNouveau)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Espace.l, Espace.xs, Espace.l, Espace.xxl),
            children: [
              TextFormField(
                key: const Key('champ-nom-client-form'),
                controller: _nom,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: context.t.clientChampNom),
                validator: (v) => (v == null || v.trim().isEmpty) ? context.t.communObligatoire : _erreursChamps['nom'],
              ),
              const SizedBox(height: Espace.m),
              TextFormField(
                key: const Key('champ-telephone-client-form'),
                controller: _telephone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: context.t.clientTelephoneFacultatif, helperText: context.t.clientTelephoneAide),
                validator: (_) => _erreursChamps['telephone'],
              ),
              const SizedBox(height: Espace.m),
              TextFormField(
                key: const Key('champ-adresse-client-form'),
                controller: _adresse,
                decoration: InputDecoration(labelText: context.t.clientAdresse),
                validator: (_) => _erreursChamps['adresse'],
              ),
              const SizedBox(height: Espace.xl),
              if (_erreur != null) MessageErreur(_erreur!),
              FilledButton(
                key: const Key('bouton-enregistrer-client'),
                onPressed: _enCours ? null : _enregistrer,
                child: _enCours
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(_modification ? context.t.communEnregistrer : context.t.clientCreer),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
