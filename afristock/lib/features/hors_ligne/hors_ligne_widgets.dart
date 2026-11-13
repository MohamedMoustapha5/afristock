import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/langue.dart';
import '../../core/theme.dart';
import 'file_attente.dart';
import 'hors_ligne_models.dart';
import 'synchroniseur.dart';

/// Lance la synchronisation à l'ouverture de l'application puis régulièrement, tant que l'utilisateur est connecté.
class DeclencheurSync extends ConsumerStatefulWidget {
  const DeclencheurSync({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DeclencheurSync> createState() => _DeclencheurSyncState();
}

class _DeclencheurSyncState extends ConsumerState<DeclencheurSync> {
  Timer? _minuteur;

  @override
  void initState() {
    super.initState();
    final intervalle = ref.read(intervalleSyncProvider);
    if (intervalle == null) return;
    Future.microtask(_tour);
    _minuteur = Timer.periodic(intervalle, (_) => _tour());
  }

  Future<void> _tour() async {
    if (!mounted) return;
    final synchro = ref.read(synchroniseurProvider.notifier);
    if (ref.read(horsLigneProvider)) await synchro.verifierConnexion();
    if (mounted && !ref.read(horsLigneProvider)) await synchro.synchroniser();
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Écran courant avec, au-dessus, le bandeau qui prévient quand on est hors ligne ou qu'il reste des ventes à envoyer.
class ContenuAvecBandeau extends ConsumerWidget {
  const ContenuAvecBandeau({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final horsLigne = ref.watch(horsLigneProvider);
    final file = ref.watch(fileAttenteProvider);
    final enCours = ref.watch(synchroniseurProvider).enCours;
    final attente = file.where((o) => o.etat == EtatOperation.enAttente).length;
    final conflits = file.where((o) => o.etat == EtatOperation.conflit).length;
    final t = context.t;

    // (texte, couleur de fond, couleur du texte, icône)
    final (String, Color, Color, IconData)? contenu = switch ((horsLigne, attente, conflits, enCours)) {
      (true, final a, _, _) => (a > 0 ? t.syncHorsLigneAttente(a) : t.syncHorsLigne, Couleurs.attentionClair, Couleurs.attention, Icons.cloud_off_rounded),
      (_, _, final c, _) when c > 0 => (t.syncAVerifier(c), Couleurs.dangerClair, Couleurs.danger, Icons.error_outline_rounded),
      (_, _, _, true) => (t.syncEnCours, Couleurs.bleuClair, Couleurs.bleuProfond, Icons.sync_rounded),
      (_, final a, _, _) when a > 0 => (t.syncAEnvoyer(a), Couleurs.bleuClair, Couleurs.bleuProfond, Icons.cloud_upload_outlined),
      _ => null,
    };

    if (contenu == null) return child;
    final (texte, fond, couleur, icone) = contenu;

    return Column(children: [
      Material(
        color: fond,
        child: InkWell(
          key: const Key('bandeau-reseau'),
          onTap: () => context.push('/synchronisation'),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Espace.l, vertical: Espace.s),
              child: Row(children: [
                Icon(icone, size: 18, color: couleur),
                const SizedBox(width: Espace.s),
                Expanded(child: Text(texte, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: couleur, fontWeight: FontWeight.w600))),
                Icon(Icons.chevron_right_rounded, size: 18, color: couleur),
              ]),
            ),
          ),
        ),
      ),
      // Le bandeau gère déjà la zone de la barre d'état : l'écran dessous ne doit pas la réserver une seconde fois.
      Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: child)),
    ]);
  }
}
