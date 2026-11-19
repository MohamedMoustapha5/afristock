# Design system AfriStock

L'interface reproduit la **maquette fournie** (écrans mobiles et console d'administration). Tout le style vit dans `afristock/lib/core/` : [theme.dart](../afristock/lib/core/theme.dart) (couleurs, formes, thème Material), [widgets.dart](../afristock/lib/core/widgets.dart) et [logo.dart](../afristock/lib/core/logo.dart) (composants partagés). Un écran n'a jamais de couleur ou d'espacement « en dur » : il utilise ces constantes.

## Identité
- **Police** : Poppins, embarquée (`assets/fonts/`, licence OFL) : aucun téléchargement, fonctionne hors connexion.
- **Couleurs** : bleu d'action `#0566D8` (boutons, liens, onglet actif), bleu de marque `#0A7BFF` (logo, courbes), bleu nuit `#031A3A` (cartes sombres, puces actives), fond `#F5F8FF`, texte `#05173A`.
- **Sémantique** (pastilles) : vert `#15803D` sur `#DCFCE7` = en ordre / payée ; jaune `#92400E` sur `#FEF0C7` = attention ; rouge `#B91C1C` sur `#FEE2E2` = retard / rupture ; bleu `#1E40AF` sur `#DCE9FD` = information.
- **Logo** : pictogramme vectoriel (trois barres + flèche, `MarqueAfriStock`) et nom « AfriStock » en deux couleurs (`LogoAfriStock`). L'image d'origine est dans `assets/images/logo-afristock.png` ; les icônes web et Android en sont tirées.

## Principes
- **Cartes** blanches, coins de 22, ombre douce, sans bordure. Cartes sombres (bleu nuit) pour les soldes de dettes.
- **Puces** (`ChoiceChip`) : active = bleu nuit, texte blanc ; inactive = blanche à bord fin. Sans coche.
- **Champs** : étiquette grise **au-dessus** (`ChampAvecEtiquette`), saisie à coins de 16, texte d'aide grisé.
- **Boutons** : principal plein bleu, secondaire à contour bleu, destructif à contour rouge pâle ; coins de 16.
- **Titres** de page en 24 gras, sans barre d'application ; actions de navigation en liens bleus (« Retour », « Annuler », « Fermer »).
- **Barre du bas** : Accueil, Ventes, Stock, Clients, Plus. Icônes à contour, onglet actif en bleu avec libellé en gras, sans pastille.
- **États complets** : chargement, vide, erreur réseau avec « Réessayer », erreurs de saisie sous chaque champ.
- **Pas d'émoji** dans les textes.

## Écrans (alignés sur la maquette)
Connexion, Inscription, Tableau de bord (quatre cartes + courbe + alerte + « Nouvelle vente »), Nouvelle vente (liste avec − / +, bandeau total, mode de paiement rapide, « Encaisser »), Stock, Clients et dettes, Fiche client (achats / dettes / paiements), Rapports (Ventes, Stock, Dettes, Marges, Caisse), Nouveau produit, Ajuster le stock, Facture « Vente enregistrée », Détail d'une vente, Paramètres (onglet Plus).

## Écarts assumés avec la maquette
- **Inscription** : pas de « Étape 1 sur 2 » ni de « code de vérification » : l'envoi d'un code (SMS ou e-mail) n'existe pas encore. Le champ « Téléphone » accepte aussi un e-mail (nécessaire pour réinitialiser le mot de passe).
- **Nouvelle vente** : le mode choisi dans le bandeau ouvre directement le paiement ; la remise par ligne, le client et les paiements en plusieurs modes restent sur l'écran de récapitulatif.
- **Fiche client / liste** : les boutons « Relancer » et « Rembourser » sont sur la fiche d'un client (ils agissent sur ce client), pas sous la liste.
- **Stock** : « Valeur » est la valeur du stock au prix d'achat (la maquette affichait « à calculer »).
- **Console admin** : « Relancer » (ligne en retard) ouvre la fenêtre de l'abonnement ; l'envoi automatique d'un rappel n'existe pas encore. Les cartes de plans affichent le prix et les limites réels ; les lignes de fonctionnalités se saisissent dans « Modifier le plan ».

## Console d'administration (Filament)
Barre latérale bleu nuit (Vue d'ensemble, Entreprises, Plans et abonnements, Statistiques d'usage), fond bleuté, cartes arrondies, onglets en pastilles, pastilles de statut. Le style est dans `afristock-api/resources/views/filament/theme.blade.php`, branché sur le panneau par `AdminPanelProvider`.

## Composants réutilisables
`ContenuCentre`, `LogoAfriStock`, `MarqueAfriStock`, `IconeBarres`, `IconeTeintee`, `SectionTitre`, `EtatVide`, `EtatErreur`, `Pastille`, `ChampAvecEtiquette` ; `MessageErreur` (formulaires). Règle : réutiliser ces composants plutôt que d'en recréer, et ajouter ici tout nouveau composant partagé.
