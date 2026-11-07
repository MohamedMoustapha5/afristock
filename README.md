# AfriStock

Application mobile de gestion commerciale pour les PME africaines (boutiques, boulangeries, quincailleries…) : stock, ventes, clients, dettes et facturation, pensée pour le Cameroun (FCFA, TVA 19,25 %, Mobile Money) et pour une connexion Internet instable.

> *Gagnez du temps · Gérez mieux · Développez votre commerce*

## Contenu du dépôt

| Dossier | Rôle | Technologies |
|---|---|---|
| [`afristock/`](afristock) | Application mobile (Android, iOS, navigateur) | Flutter / Dart, Riverpod, go_router, Dio |
| [`afristock-api/`](afristock-api) | API et logique métier | Laravel 13 (PHP 8.4), PostgreSQL, Sanctum, DomPDF |
| [`docs/`](docs) | Documentation, plan, scénarios de test | Markdown |

## Où en est le projet

Sprints 1 à 3 sur 6 terminés : comptes et rôles, produits et stock avec alertes, ventes (espèces, Mobile Money, crédit), factures PDF, annulations. Suivi détaillé, case par case, dans [`docs/PLAN.md`](docs/PLAN.md).

## Démarrer

Tout est expliqué dans [`docs/DEMARRAGE.md`](docs/DEMARRAGE.md) (Windows / WAMP) : lancer l'API, lancer l'application, comptes de démonstration, lancer les tests.

En bref :

```powershell
# API (PostgreSQL requis)
cd afristock-api
php artisan migrate
php artisan db:seed --class=DemoSeeder     # entreprise de démonstration
.\serve.ps1                                # http://127.0.0.1:8080/api/v1

# Application
cd afristock
flutter run -d chrome
```

## Documentation

- [`docs/ANALYSE.md`](docs/ANALYSE.md) : architecture, base de données, fonctionnalités (issus du cahier des charges v2.0)
- [`docs/PLAN.md`](docs/PLAN.md) : plan de développement et avancement
- [`docs/DESIGN.md`](docs/DESIGN.md) : charte et composants visuels
- [`docs/fonctionnalites/`](docs/fonctionnalites) : une fiche par fonctionnalité
- [`docs/tests/`](docs/tests) : scénarios de test manuel

## Sécurité

Les fichiers `.env` ne sont jamais publiés. Le compte de démonstration (`DemoSeeder`) est réservé au développement et refuse de s'exécuter en production.
