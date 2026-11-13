# VEN-12, NOT-02, NOT-03 — Mode hors-ligne et synchronisation

**Priorité** : M (VEN-12, NOT-02), S (NOT-03) · **Sprint** : 6c · **Statut** : implémenté pour les **ventes** · **Code** : `lib/features/hors_ligne/`, `lib/core/stockage_local.dart`

## Ce que l'utilisateur vit
1. **Connexion coupée** (pas de réseau, serveur injoignable) : un bandeau orange apparaît en haut : « Hors ligne · 1 vente en attente ».
2. **On continue à vendre** : la caisse, la recherche de produits et le choix d'un client fonctionnent à partir de la **copie du catalogue** gardée sur l'appareil. À l'encaissement, un message confirme « Vente enregistrée hors ligne » et la vente apparaît dans l'onglet Ventes, section **À envoyer**. Le stock affiché baisse localement : on ne peut pas revendre ce qui est parti.
3. **La connexion revient** : l'application s'en aperçoit (test toutes les 30 secondes) et envoie les ventes **dans l'ordre**, toute seule. Le bandeau devient « 1 vente à envoyer » puis disparaît. On peut aussi forcer l'envoi : bandeau → écran **Synchronisation** → « Synchroniser maintenant ».
4. **Si le serveur refuse une vente** (stock insuffisant parce qu'un collègue a vendu entre-temps, client supprimé…) : elle passe en **« À vérifier »** avec la raison. L'utilisateur choisit **Réessayer** (après avoir corrigé la cause) ou **Abandonner** (confirmation). Les autres ventes continuent normalement.
5. **Se déconnecter** avec des ventes non envoyées : l'application prévient ; elles restent sur l'appareil et partent à la prochaine connexion **avec le même compte**.

## Règles qui protègent les données
- **Aucun doublon** : chaque vente a un identifiant (uuid) créé à l'ouverture du panier. Si la connexion tombe en plein envoi et que la vente est renvoyée, le serveur la reconnaît et ne l'enregistre qu'une fois.
- **Seul un défaut de réseau** (aucune réponse du serveur) déclenche le mode hors-ligne. Un refus du serveur (stock insuffisant, droit manquant) reste une erreur normale affichée tout de suite.
- **Un compte n'envoie que ses propres opérations** : chaque opération est rattachée à l'entreprise et à l'utilisateur ; sur un appareil partagé, un autre compte ne peut ni les voir ni les envoyer. La copie du catalogue est aussi propre à chaque compte.
- Les opérations **survivent à la fermeture** de l'application ou du navigateur.
- Un **conflit n'est jamais renvoyé automatiquement** : seul l'utilisateur décide.
- La copie du catalogue n'est rafraîchie que quand plus rien n'attend d'être envoyé (sinon elle effacerait le stock déjà vendu hors ligne) ; elle est refaite au plus toutes les 10 minutes, et après chaque envoi réussi.

## Ce qui fonctionne hors ligne, ou pas
| Hors ligne | Nécessite une connexion |
|---|---|
| Vendre (espèces, Mobile Money, crédit à un client existant) | Créer un client, un produit, une entrée de stock |
| Chercher un produit ou un client (copie locale) | Remboursement d'une dette |
| Voir les ventes en attente, abandonner, réessayer | Annuler une vente, partager la facture PDF |
| | Tableau de bord, rapports, notifications |

## Choix techniques
- Le cahier des charges prévoit une base locale **Drift (SQLite)**. Sur navigateur (Chrome), Drift demande des fichiers WebAssembly et un worker dédiés ; pour que ce mode fonctionne **partout dès maintenant** (téléphone et navigateur), le stockage passe par une petite interface `StockageLocal` (clé/valeur JSON, `shared_preferences`). Passer à Drift plus tard ne touchera que ce fichier.
- Le mode hors-ligne s'appuie sur des **dépôts décorateurs** (`StockRepositoryHorsLigne`, `ClientsRepositoryHorsLigne`, `VentesRepositoryHorsLigne`) : les écrans ne savent pas s'ils sont en ligne ou non.
- Détection : chaque appel au serveur met à jour l'état « hors ligne » (aucune réponse = hors ligne, n'importe quelle réponse, même une erreur = en ligne), sans dépendance supplémentaire.

## Limites connues
Seules les **ventes** sont gérées hors ligne ; le catalogue copié peut être légèrement en retard (stock vendu par d'autres appareils depuis la dernière copie : c'est le serveur qui tranche, d'où les conflits « À vérifier ») ; pas de résolution automatique des conflits ; pas de chiffrement de la copie locale (à prévoir avec Drift/SQLCipher pour les téléphones partagés) ; au-delà de 90 jours sans connexion, le jeton expire et il faut se reconnecter (les ventes en attente restent gardées).

## Tests
`hors_ligne_test.dart` (31 tests) : détection du réseau (intercepteur), vente hors ligne (stock local, crédit, refus non confondu avec coupure), file d'attente (persistance, isolation par compte), synchronisation (ordre, coupure, panne 500, conflit, réessai, renvoi sans doublon, comptes séparés, pas de double lancement), catalogue (recherche, filtres, absence de copie, stock jamais négatif), écrans (bandeau, page de synchronisation, abandon, réessai, parcours complet de vente sans connexion puis envoi, déconnexion avec confirmation, anglais). Un bug réel a été trouvé et corrigé par ces tests : une boîte de dialogue de l'accueil fermait l'accueil entier (onglet à navigateur imbriqué).
