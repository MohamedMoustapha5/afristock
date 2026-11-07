# Langues : français et anglais

**Statut** : implémenté · **Code** : `lib/l10n/app_fr.arb`, `app_en.arb`, `lib/core/langue.dart`, `lib/core/selecteur_langue.dart` ; côté API `SetLocale`, `lang/en.json`, `lang/fr/validation.php`

## Pour l'utilisateur
- Icône de langue (traduction) en haut à droite des écrans de connexion, d'inscription, de mot de passe oublié et de l'accueil : **Français** ou **English**, effet immédiat, sans redémarrer.
- Le choix est **mémorisé** sur l'appareil. Au premier lancement : la langue du téléphone ou du navigateur si c'est le français ou l'anglais, sinon le français.
- Tout est traduit : écrans, messages d'erreur, calendriers et boutons système, **factures PDF**, **rapports PDF et Excel**, e-mail de réinitialisation, messages de l'API.
- Les nombres suivent la langue : `13 500 FCFA` en français, `13,500 FCFA` en anglais ; `12,5` / `12.5`.
- Les noms de rôles et les unités de vente (pièce, sac…) sont affichés dans la langue courante.

## Pour le développeur
- Textes de l'application : fichiers ARB (`lib/l10n/`), générés en `AppLocalizations` (`flutter gen-l10n`, lancé automatiquement par `flutter run` et `flutter test`). Dans un widget : `context.t.cle`. Hors widget : `Langue.textes.cle`.
- **Ajouter un texte** : ajouter la clé aux deux fichiers ARB (même clé, même paramètres). Un test échoue si une clé manque dans une langue, si un texte est vide ou si les paramètres diffèrent.
- L'application envoie `Accept-Language: fr|en` à chaque requête. L'API traduit ses messages avec `__('texte français')` ; la traduction anglaise est dans `lang/en.json` (la clé est le texte français, sans fichier `fr.json`).
- Messages de validation Laravel : `lang/fr/validation.php` et `lang/en/validation.php`.

## Ce qui reste dans la langue d'origine
Les **données** saisies par les utilisateurs (noms de produits, clients, motifs d'ajustement) et les libellés écrits en base par le système (par exemple le motif « Stock initial » ou « Annulation FAC-… » d'un mouvement de stock, les noms de plans d'abonnement) ne sont pas traduits.

## Tests
Application : `langue_test.dart` (démarrage en anglais, bascule et mémorisation, connexion traduite, écrans de données, formats de nombres, en-tête `Accept-Language`, cohérence des fichiers ARB). API : `MotDePasseEtLangueTest` (français par défaut, anglais sur demande, langue non gérée, pas de fuite d'une requête à l'autre, validation, exports).
