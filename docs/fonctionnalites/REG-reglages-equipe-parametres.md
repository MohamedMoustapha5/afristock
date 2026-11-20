# Réglages : équipe, paramètres de l'entreprise (écrans)

**Exigences** : UTI-03, UTI-04, PAR-01 à PAR-04, STK-06 · **Statut** : implémenté · **Code** : `lib/features/equipe/`, `lib/features/parametres/`, `lib/features/reglages/`
L'API existait depuis le Sprint 1 ; ces écrans la rendent utilisable sans Postman. Règles et endpoints : [UTI-03/04](UTI-03-04-roles-et-employes.md), [PAR](PAR-parametres-entreprise.md).

## Onglet « Réglages »
Troisième onglet de la barre du bas. Chaque entrée n'apparaît que si le rôle y a droit, et l'onglet disparaît s'il n'y en a aucune :

| Entrée | Permission | Rôle concerné |
|---|---|---|
| Équipe | `utilisateurs.gerer` | propriétaire |
| Paramètres de l'entreprise | `parametres.gerer` | propriétaire |
| Catégories de produits | `produits.gerer` | propriétaire, magasinier |

Le vendeur et le comptable n'ont pas cet onglet. Les droits sont de toute façon rechargés côté serveur : masquer un écran n'est qu'un confort, jamais la protection.

## Équipe
- **Liste** : nom, rôle, contact (e-mail ou téléphone), pastille « Désactivé ». Tirer pour rafraîchir.
- **Nouvel employé** : nom, e-mail *ou* téléphone (un « @ » indique un e-mail), mot de passe de 8 caractères minimum, rôle (Vendeur / Caissier, Magasinier, Comptable).
- **Modifier** (toucher un employé) : nom, rôle, mot de passe (facultatif, vérifié s'il est saisi), interrupteur « Compte actif ». Seuls les champs réellement changés sont envoyés.
- **Le propriétaire** n'a ni rôle modifiable ni interrupteur : il ne peut pas être désactivé ni rétrogradé.
- Erreurs affichées : identifiant déjà utilisé (sous le champ), limite d'utilisateurs du plan (bandeau). Désactiver un employé lui retire l'accès immédiatement, y compris sur son téléphone déjà connecté.

## Paramètres de l'entreprise
Trois blocs : **Entreprise** (nom, adresse, téléphone, NIU), **Facturation et taxes** (TVA, préfixe des factures, mentions légales), **Stock** (seuil d'alerte par défaut).
- Validation avant envoi : nom obligatoire, TVA entre 0 et 100 (virgule acceptée : `19,25`), préfixe de 1 à 10 caractères (lettres, chiffres, tirets), seuil positif.
- Après enregistrement, le nom de l'entreprise change aussi dans l'en-tête de l'accueil, sans déconnexion.
- La devise est fixée à XAF (FCFA) en V1.

## Filtre par catégorie (liste des produits)
Une pastille « Catégorie » s'ajoute aux filtres de la liste et ouvre un menu des catégories, avec « Toutes les catégories ». Elle n'apparaît que s'il existe au moins une catégorie.

## Corrigé au passage
Réponse de l'API à la création d'un employé ou d'une entreprise : le champ `statut` était vide (la valeur par défaut de la base n'était pas relue). L'écran affichait donc l'employé comme désactivé juste après sa création. Le modèle `User` porte maintenant ses valeurs par défaut ; un test le vérifie.

## Pas encore fait
Modifier l'e-mail ou le téléphone d'un employé. (Logo : [MED-photos-et-logo.md](MED-photos-et-logo.md) ; journal : [JOU-journal-activite.md](JOU-journal-activite.md).)

## Tests
`reglages_test.dart` (droits des onglets, création et modification d'employé, limite du plan, paramètres, filtre catégorie, mise à jour de l'en-tête) ; `live_equipe_test.dart` (même parcours contre la vraie API) ; côté API, `test_les_reponses_de_creation_contiennent_le_statut_actif`.
