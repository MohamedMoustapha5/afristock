<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\CategorieController;
use App\Http\Controllers\Api\V1\ClientController;
use App\Http\Controllers\Api\V1\EmployeController;
use App\Http\Controllers\Api\V1\ParametreController;
use App\Http\Controllers\Api\V1\ProduitController;
use App\Http\Controllers\Api\V1\StockController;
use App\Http\Controllers\Api\V1\VenteController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('/ping', fn () => ['app' => 'AfriStock', 'status' => 'ok']);

    Route::middleware('throttle:10,1')->group(function () {
        Route::post('/auth/register', [AuthController::class, 'register']);
        Route::post('/auth/login', [AuthController::class, 'login']);
    });

    Route::middleware(['auth:sanctum', 'compte.actif'])->group(function () {
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/auth/me', [AuthController::class, 'me']);

        Route::middleware('permission:parametres.gerer')->group(function () {
            Route::get('/parametres', [ParametreController::class, 'show']);
            Route::put('/parametres', [ParametreController::class, 'update']);
        });

        // Produits et stock (Sprint 2)
        Route::middleware('permission:produits.voir,produits.gerer')->group(function () {
            Route::get('/categories', [CategorieController::class, 'index']);
            Route::get('/produits', [ProduitController::class, 'index']);
            Route::get('/produits/alertes', [ProduitController::class, 'alertes']);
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

        Route::get('/clients', [ClientController::class, 'index'])->middleware('permission:clients.voir,clients.gerer');
        Route::post('/clients', [ClientController::class, 'store'])->middleware('permission:clients.gerer');

        Route::middleware('permission:utilisateurs.gerer')->prefix('employes')->group(function () {
            Route::get('/', [EmployeController::class, 'index']);
            Route::post('/', [EmployeController::class, 'store']);
            Route::put('/{id}', [EmployeController::class, 'update'])->whereNumber('id');
        });
    });
});
