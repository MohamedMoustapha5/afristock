# Design system AfriStock

Tout le style vit dans `afristock/lib/core/` : [theme.dart](../afristock/lib/core/theme.dart) (couleurs, formes, thème Material) et [widgets.dart](../afristock/lib/core/widgets.dart) (composants réutilisables). Un écran n'a jamais de couleur ou d'espacement « en dur » : il utilise ces constantes, ce qui garde l'ensemble cohérent et permet de changer l'apparence en un seul endroit.

## Identité
- **Police** : Poppins (celle de la charte), embarquée dans l'application (`assets/fonts/`, licence OFL) : aucun téléchargement, fonctionne hors connexion. Graisses 400, 500, 600, 700.
- **Couleurs** de la charte : bleu vif `#0073FF` (actions, éléments actifs), bleu nuit `#051A36` (en-têtes, textes forts). Fond général bleuté `#F3F6FB` pour faire ressortir les cartes blanches.
- **Sémantique** : vert = succès/en ordre, orange = stock bas/attention, rouge = rupture/erreur. Chaque teinte a une version claire pour les fonds de pastilles.
- **Logo** : pastille + « AfriStock » en deux couleurs (`LogoAfriStock`), version claire sur fond sombre.

## Principes
- **Cartes** blanches à bordure fine, coins arrondis (20), sans ombre lourde ; une carte d'alerte prend la couleur de son état (bordure orange ou rouge).
- **Échelle d'espacement** multiple de 4 (`Espace.xs … xxl`) et rayons (`Rayon.petit/moyen/grand`).
- **Hiérarchie** : titre de section en petites capitales grisées (`SectionTitre`), titres d'éléments en semi-gras, détails en gris.
- **Un écran = un but** : liste, fiche, formulaire ; actions principales en bouton plein bleu, secondaires en bouton à contour.
- **États complets** : chargement, vide (`EtatVide` avec icône et conseil), erreur réseau (`EtatErreur` + Réessayer), erreurs de saisie sous chaque champ.
- **Pas d'émoji ni de symbole exotique** dans les textes (« → », 👋) : ils dépendent d'une police de secours absente hors connexion et s'affichaient en carrés vides.

## Navigation et écrans
- **Téléphone** : barre en bas (Accueil, Produits, Réglages), onglets affichés selon les droits du rôle.
- **Grand écran / navigateur** (≥ 840 px) : rail latéral, contenu centré et limité à 720 px de large.
- **Connexion / inscription** : en-tête dégradé avec logo, formulaire dans une carte qui le chevauche.
- **Accueil** : en-tête de bienvenue (prénom, entreprise, rôle), carte d'alertes de stock, accès rapides, abonnement.
- **Produits** : recherche arrondie + bouton de filtre par catégorie (toujours visible), filtres d'état, cartes avec initiale colorée selon l'état du stock.
- **Fiche produit** : grand stock avec jauge par rapport au seuil d'alerte, tableau d'informations, historique en lignes colorées (entrée verte, sortie rouge).

## Composants réutilisables (`core/widgets.dart`)
`ContenuCentre`, `LogoAfriStock`, `IconeTeintee`, `SectionTitre`, `EtatVide`, `EtatErreur`, `Pastille` ; côté formulaires : `MessageErreur`.
Règle pour les sprints suivants : réutiliser ces composants plutôt que d'en recréer, et ajouter ici tout nouveau composant partagé.

## Voir le rendu sans lancer l'application
Un script génère des captures d'écran fidèles (vraie police, vraies icônes) à partir de données fictives :
```powershell
cd afristock
flutter test tool/capture/capture_test.dart --update-goldens "--dart-define=CAPTURE_DIR=C:/chemin/des/captures"
```
Il produit 12 images (connexion, inscription, accueil, produits, fiche, réglages, équipe, formulaires, grand écran). Il est hors de `test/` : il ne ralentit pas la suite de tests habituelle.
Particularité du rendu de test : le contour noir autour du bouton flottant (« + Produit ») n'apparaît que sur ces captures ; le thème par défaut de Flutter le produit aussi. Il n'est pas présent dans l'application.

## Pas encore fait
Mode sombre ; animations de transition ; icône et écran de démarrage de l'application (stores) ; illustrations personnalisées.
