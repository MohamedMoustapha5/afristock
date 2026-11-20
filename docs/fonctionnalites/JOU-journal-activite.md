# UTI-05 — Journal d'activité (consultation)

**Priorité** : S · **Statut** : implémenté (API + écran) · **Code** : `JournalController`, `JournalActivite`, `features/journal/` (Flutter)

## Rôle
Le propriétaire voit **qui a fait quoi, et quand** dans son entreprise : ventes créées ou annulées, remboursements, produits et clients ajoutés ou modifiés, employés, paramètres, logo, connexions…

## API
`GET /api/v1/journal?action=&user_id=&per_page=&page=` — réservé à la permission `utilisateurs.gerer` (propriétaire). Les entrées de l'entreprise de l'utilisateur uniquement, **les plus récentes d'abord**, paginées (`meta.current_page`, `meta.last_page`, `meta.total`).
Chaque entrée : `id`, `action` (code), `entite`, `details` (objet, liste ou `null` selon l'action), `utilisateur` (nom), `date`.

## Écran
**Plus → Journal d'activité** (visible du seul propriétaire). Liste « Action — précision — auteur · date heure », 30 lignes par page et bouton **Voir plus**, tirer pour actualiser.
- Les codes d'action sont traduits en français/anglais (clés `journalAction_*`) ; un code inconnu (API plus récente que l'application) s'affiche « Action : code ».
- Une vente affiche son numéro et son montant ; une annulation, son motif.
- Les actions faites par l'équipe AfriStock depuis la console (suspension, réactivation, changement d'abonnement) portent `par_administrateur` : l'auteur affiché est « Équipe AfriStock », pas le compte administrateur.

## Limites
Pas de filtre par utilisateur ou par action dans l'écran (l'API les accepte) ; pas d'export ; les connexions sont journalisées, donc le journal peut contenir beaucoup de lignes « Connexion ».

## Tests
`test/journal_test.dart` (5 tests) : entrée réservée au propriétaire, libellés/auteur/date/précisions, pagination « Voir plus », journal vide, action inconnue. Côté API : `AmeliorationsTest` (journal listé avec auteur, filtres par action et utilisateur, réservé au propriétaire et isolé par entreprise).
