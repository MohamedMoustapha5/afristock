import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/langue.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'notifications_models.dart';
import 'notifications_repository.dart';

/// Cloche de l'accueil : nombre de notifications non lues, ouvre le centre de notifications.
class ClocheNotifications extends ConsumerWidget {
  const ClocheNotifications({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nonLues = ref.watch(compteurNotificationsProvider).valueOrNull ?? 0;

    return IconButton(
      key: const Key('cloche-notifications'),
      tooltip: context.t.notifTitre,
      onPressed: () => context.push('/notifications'),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications_none_rounded, color: Colors.white),
          if (nonLues > 0)
            Positioned(
              right: -6,
              top: -5,
              child: Container(
                key: const Key('badge-notifications'),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 17),
                decoration: BoxDecoration(color: Couleurs.danger, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  nonLues > 99 ? '99+' : '$nonLues',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Centre de notifications (NOT-01) : ruptures, stocks bas et dettes échues.
class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  Future<void> _ouvrir(BuildContext context, WidgetRef ref, NotificationItem n) async {
    final repo = ref.read(notificationsRepositoryProvider);
    final destination = switch (n.type) {
      TypeNotification.rupture || TypeNotification.stockBas => n.produitId == null ? null : '/produits/${n.produitId}',
      TypeNotification.detteEchue => n.clientId == null ? null : '/clients/${n.clientId}',
      TypeNotification.abonnementFin => '/abonnement',
      TypeNotification.inconnu => null,
    };
    if (!n.lue) {
      try {
        await repo.marquerLue(n.id);
      } on ApiException {
        // Le badge se corrigera au prochain rafraîchissement ; l'ouverture de la fiche reste possible.
      }
      actualiserNotifications(ref);
    }
    if (destination != null && context.mounted) context.push(destination);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liste = ref.watch(listeNotificationsProvider);
    final nonLues = liste.valueOrNull?.nonLues ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t.notifTitre),
        actions: [
          if (nonLues > 0)
            IconButton(
              key: const Key('tout-marquer-lu'),
              tooltip: context.t.notifToutLu,
              icon: const Icon(Icons.done_all_rounded),
              onPressed: () async {
                await ref.read(notificationsRepositoryProvider).toutesLues();
                actualiserNotifications(ref);
              },
            ),
        ],
      ),
      body: liste.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EtatErreur(
          message: e is ApiException ? e.message : context.t.communChargementImpossible,
          onRetry: () => ref.invalidate(listeNotificationsProvider),
        ),
        data: (page) => RefreshIndicator(
          onRefresh: () async {
            actualiserNotifications(ref);
            await ref.read(listeNotificationsProvider.future);
          },
          child: page.items.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 80),
                    EtatVide(icone: Icons.notifications_off_outlined, titre: context.t.notifAucune, message: context.t.notifAucuneAide),
                  ],
                )
              : ContenuCentre(
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(Espace.l, Espace.s, Espace.l, Espace.xxl),
                    itemCount: page.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Espace.s),
                    itemBuilder: (context, i) => _Carte(page.items[i], onTap: () => _ouvrir(context, ref, page.items[i])),
                  ),
                ),
        ),
      ),
    );
  }
}

class _Carte extends StatelessWidget {
  const _Carte(this.n, {required this.onTap});

  final NotificationItem n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final texte = Theme.of(context).textTheme;

    final (icone, couleur, titre, message) = switch (n.type) {
      TypeNotification.rupture => (Icons.report_gmailerrorred_outlined, Couleurs.danger, t.notifTitreRupture, t.notifRupture(n.produit)),
      TypeNotification.stockBas => (
          Icons.warning_amber_rounded,
          Couleurs.attention,
          t.notifTitreStockBas,
          t.notifStockBas(n.produit, '${formatQuantite(n.stock)} ${libelleUnite(context, n.unite)}')
        ),
      TypeNotification.detteEchue => (
          Icons.account_balance_wallet_outlined,
          Couleurs.attention,
          t.notifTitreDette,
          t.notifDetteEchue(n.client, formatFcfa(n.montant), n.numero, n.jours)
        ),
      TypeNotification.abonnementFin => (
          Icons.workspace_premium_outlined,
          Couleurs.attention,
          t.notifTitreAbonnement,
          t.notifAbonnementFin(n.jours, n.plan, n.dateFin == null ? '' : formatDate(n.dateFin!))
        ),
      TypeNotification.inconnu => (Icons.notifications_none_rounded, Couleurs.texteSecondaire, t.notifTitre, ''),
    };

    return Card(
      key: Key('notification-${n.id}'),
      clipBehavior: Clip.antiAlias,
      color: n.lue ? null : Couleurs.bleuClair,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Espace.m),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconeTeintee(icone, couleur: couleur, taille: 42),
              const SizedBox(width: Espace.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text(titre, style: texte.titleSmall)),
                      if (!n.lue)
                        Container(key: Key('non-lue-${n.id}'), width: 9, height: 9, decoration: const BoxDecoration(color: Couleurs.bleu, shape: BoxShape.circle)),
                    ]),
                    const SizedBox(height: 2),
                    Text(message, style: texte.bodyMedium?.copyWith(color: Couleurs.texteSecondaire)),
                    const SizedBox(height: 4),
                    Text(_relatif(context, n.date), style: texte.bodySmall?.copyWith(color: Couleurs.texteDiscret)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « À l'instant », « Il y a 5 min », « Il y a 3 h », puis la date complète.
String _relatif(BuildContext context, DateTime date, {DateTime? maintenant}) {
  final ecart = (maintenant ?? DateTime.now()).difference(date);
  if (ecart.inMinutes < 1) return context.t.notifALinstant;
  if (ecart.inMinutes < 60) return context.t.notifIlYaMin(ecart.inMinutes);
  if (ecart.inHours < 24) return context.t.notifIlYaH(ecart.inHours);
  return formatDateHeure(date);
}
