# STK-01 / PAR-01 / VEN-04 — Photos de produits et logo de l'entreprise

**Statut** : implémenté · **Code** : `ImageController`, `ImageService`, `core/images.dart` (Flutter)

## API
| Route | Droit | Rôle |
|---|---|---|
| `POST /produits/{id}/photo` · `DELETE …` | `produits.gerer` | envoyer / supprimer la photo d'un produit |
| `GET /produits/{id}/photo` | `produits.voir` ou `produits.gerer` | lire la photo |
| `POST /entreprise/logo` · `DELETE …` | `parametres.gerer` | envoyer / supprimer le logo |
| `GET /entreprise/logo` | tout utilisateur connecté | lire le logo (il figure sur tous les écrans) |

## Règles
- Formats JPEG, PNG, WebP ; **4 Mo au maximum** à l'envoi.
- L'image est **ré-encodée** côté serveur : réduite (900 px pour un produit, 500 px pour un logo), métadonnées (GPS, appareil) et contenu caché supprimés. Ce n'est donc jamais le fichier d'origine qui est stocké.
- Stockage **privé** (`storage/app/private`), servi uniquement par l'API et **par entreprise** (une entreprise ne lit jamais les images d'une autre).
- Le logo figure sur la carte « Plus », l'accueil et la **facture PDF**.
- Chaque modification est écrite au journal d'activité (`produit_photo`, `logo_modifie`).

## Application
Formulaire produit et écran Paramètres : choix depuis la galerie/appareil photo (`image_picker`), aperçu, suppression. Repli sur une icône quand il n'y a pas d'image.

## À savoir pour la production
Ces fichiers ne sont **pas dans la base de données** : la sauvegarde doit inclure `storage/app/private` (voir [DEPLOIEMENT.md](../DEPLOIEMENT.md) §6). `client_max_body_size` de nginx et `upload_max_filesize` de PHP doivent dépasser 4 Mo.

## Tests
API : `ImagesTest` (12 tests : ajout/remplacement/suppression, ré-encodage, fichiers non-images refusés, droits, isolation, noms aléatoires, transparence du logo, logo sur la facture PDF).
