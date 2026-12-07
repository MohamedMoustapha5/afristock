<?php

use App\Http\Controllers\Api\V1\AbonnementController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\CategorieController;
use App\Http\Controllers\Api\V1\ClientController;
use App\Http\Controllers\Api\V1\DashboardController;
use App\Http\Controllers\Api\V1\DetteController;
use App\Http\Controllers\Api\V1\EmployeController;
use App\Http\Controllers\Api\V1\ImageController;
use App\Http\Controllers\Api\V1\JournalController;
use App\Http\Controllers\Api\V1\MotDePasseController;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\PaiementAbonnementController;
use App\Http\Controllers\Api\V1\ParametreController;
use App\Http\Controllers\Api\V1\ProduitController;
use App\Http\Controllers\Api\V1\RapportController;
use App\Http\Controllers\Api\V1\StockController;
use App\Http\Controllers\Api\V1\VenteController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('/ping', fn () => ['app' => 'AfriStock', 'status' => 'ok']);

    Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:10,1');
    Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:connexion');

    // Mot de passe oublié : limité pour empêcher l'envoi massif d'e-mails et les essais de codes.
    Route::post('/auth/mot-de-passe-oublie', [MotDePasseController::class, 'demander'])->middleware('throttle:5,1');
    Route::post('/auth/reinitialiser-mot-de-passe', [MotDePasseController::class, 'reinitialiser'])->middleware('throttle:10,1');

    // Un jeton de renouvellement (émis après une connexion correcte mais un abonnement expiré)
    // ne donne accès qu'à ces opérations, jamais aux autres données de l'application.
    Route::middleware(['auth:sanctum', 'token.limite'])->group(function () {
        Route::get('/abonnement', [AbonnementController::class, 'show']);
        Route::post('/abonnement/paiements', [PaiementAbonnementController::class, 'creer'])
            ->middleware('permission:parametres.gerer')->middleware('throttle:10,1');
        Route::get('/abonnement/paiements/{id}', [PaiementAbonnementController::class, 'statut'])
            ->whereUuid('id')->middleware('permission:parametres.gerer')->middleware('throttle:30,1');
    });

    Route::middleware(['auth:sanctum', 'token.limite', 'compte.actif'])->group(function () {
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/auth/me', [AuthController::class, 'me']);
        Route::get('/entreprise/logo', [ImageController::class, 'logo']);   // tous les rôles : le logo figure sur les écrans
        Route::middleware('permission:parametres.gerer')->group(function () {
            Route::get('/parametres', [ParametreController::class, 'show']);
            Route::put('/parametres', [ParametreController::class, 'update']);
            Route::post('/entreprise/logo', [ImageController::class, 'enregistrerLogo']);
            Route::delete('/entreprise/logo', [ImageController::class, 'supprimerLogo']);
        });

        // Produits et stock (Sprint 2)
        Route::middleware('permission:produits.voir,produits.gerer')->group(function () {
            Route::get('/categories', [CategorieController::class, 'index']);
            Route::get('/produits', [ProduitController::class, 'index']);
            Route::get('/produits/alertes', [ProduitController::class, 'alertes']);
            Route::get('/produits/{id}/photo', [ImageController::class, 'photoProduit'])->whereNumber('id');
            Route::get('/produits/{id}', [ProduitController::class, 'show'])->whereNumber('id');
        });

        Route::middleware('permission:produits.gerer')->group(function () {
            Route::post('/categories', [CategorieController::class, 'store']);
            Route::put('/categories/{id}', [CategorieController::class, 'update'])->whereNumber('id');
            Route::delete('/categories/{id}', [CategorieController::class, 'destroy'])->whereNumber('id');
            Route::post('/produits', [ProduitController::class, 'store']);
            Route::put('/produits/{id}', [ProduitController::class, 'update'])->whereNumber('id');
            Route::delete('/produits/{id}', [ProduitController::class, 'archiver'])->whereNumber('id');
            Route::post('/produits/{id}/restaurer', [ProduitController::class, 'restaurer'])->whereNumber('id');
            Route::post('/produits/{id}/photo', [ImageController::class, 'enregistrerPhoto'])->whereNumber('id');
            Route::delete('/produits/{id}/photo', [ImageController::class, 'supprimerPhoto'])->whereNumber('id');
        });

        Route::middleware('permission:stock.gerer')->group(function () {
            Route::post('/stock/entrees', [StockController::class, 'entree']);
            Route::post('/stock/ajustements', [StockController::class, 'ajustement']);
        });

        Route::get('/stock/mouvements', [StockController::class, 'mouvements'])
            ->middleware('permission:stock.gerer,rapports.voir');

        // Ventes et clients (Sprint 3)
        Route::post('/ventes', [VenteController::class, 'store'])->middleware('permission:ventes.creer');
        Route::middleware('permission:ventes.voir')->group(function () {
            Route::get('/ventes', [VenteController::class, 'index']);
            Route::get('/ventes/encaissements', [VenteController::class, 'encaissements']);
            Route::get('/ventes/{id}', [VenteController::class, 'show'])->whereNumber('id');
            Route::get('/ventes/{id}/pdf', [VenteController::class, 'pdf'])->whereNumber('id');
        });
        Route::post('/ventes/{id}/annuler', [VenteController::class, 'annuler'])
            ->whereNumber('id')->middleware('permission:ventes.annuler');

        // Tableau de bord (Sprint 5)
        Route::get('/dashboard', [DashboardController::class, 'show'])->middleware('permission:ventes.voir,rapports.voir');

        // Notifications de l'utilisateur connecté (Sprint 5c)
        Route::get('/notifications', [NotificationController::class, 'index']);
        Route::get('/notifications/compteur', [NotificationController::class, 'compteur']);
        Route::post('/notifications/lues', [NotificationController::class, 'toutesLues']);
        Route::post('/notifications/{id}/lue', [NotificationController::class, 'lue'])->whereNumber('id');

        // Rapports et exports (Sprint 5)
        // Clôture de caisse : le vendeur voit la sienne, le propriétaire et le comptable celle de tous.
        Route::get('/rapports/cloture', [RapportController::class, 'cloture'])->middleware('permission:rapports.voir,ventes.voir');
        Route::middleware('permission:rapports.voir')->prefix('rapports')->group(function () {
            Route::get('/marges', [RapportController::class, 'marges']);
            Route::get('/ventes', [RapportController::class, 'ventes']);
            Route::get('/stock', [RapportController::class, 'stock']);
            Route::get('/dettes', [RapportController::class, 'dettes']);
        });

        // Clients, dettes et remboursements (Sprint 4)
        Route::middleware('permission:clients.voir,clients.gerer')->group(function () {
            Route::get('/clients', [ClientController::class, 'index']);
            Route::get('/clients/{id}', [ClientController::class, 'show'])->whereNumber('id');
            Route::get('/clients/{id}/ventes', [ClientController::class, 'ventes'])->whereNumber('id');
            Route::get('/clients/{id}/remboursements', [ClientController::class, 'remboursements'])->whereNumber('id');
            Route::get('/dettes', [DetteController::class, 'index']);
            Route::get('/dettes/resume', [DetteController::class, 'resume']);
        });
        Route::middleware('permission:clients.gerer')->group(function () {
            Route::post('/clients', [ClientController::class, 'store']);
            Route::put('/clients/{id}', [ClientController::class, 'update'])->whereNumber('id');
        });
        Route::post('/clients/{id}/remboursements', [DetteController::class, 'rembourser'])
            ->whereNumber('id')->middleware('permission:dettes.gerer');

        Route::get('/journal', [JournalController::class, 'index'])->middleware('permission:utilisateurs.gerer');

        Route::middleware('permission:utilisateurs.gerer')->prefix('employes')->group(function () {
            Route::get('/', [EmployeController::class, 'index']);
            Route::post('/', [EmployeController::class, 'store']);
            Route::put('/{id}', [EmployeController::class, 'update'])->whereNumber('id');
        });
    });
});
