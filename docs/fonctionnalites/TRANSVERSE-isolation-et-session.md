# Transverse — isolation des entreprises et session

## Isolation multi-tenant (NF-04) — `BelongsToEntreprise`
Tous les modèles métier (catégories, produits, mouvements, et les modèles des sprints suivants) portent le trait `BelongsToEntreprise` :
- toute lecture faite par un utilisateur connecté est **automatiquement limitée à son entreprise** ;
- `entreprise_id` est rempli automatiquement à la création ;
- une ressource d'une autre entreprise est introuvable (`404`), et refusée en validation (`422`) quand elle est référencée (catégorie, produit d'un mouvement).

Limite à connaître : en console, seeders ou jobs (aucun utilisateur connecté), le filtre ne s'applique pas ; ces codes doivent filtrer explicitement. Le test d'isolation a été vérifié en désactivant volontairement le filtre : il échoue, donc il protège réellement.

## Session refusée en cours d'usage (application)
Si l'API répond 401 ou `compte_inactif` (jeton révoqué, employé désactivé, entreprise suspendue, abonnement expiré), l'application efface le jeton et revient à la connexion. Un refus de permission (`permission_refusee`) ou une erreur de validation ne déconnecte pas. Un 401 à la connexion elle-même (mauvais mot de passe) non plus.
Tests : `session_refusee_test.dart`.
