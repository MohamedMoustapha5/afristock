<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Http\Request;
use Illuminate\Http\Exceptions\ThrottleRequestsException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        // Sans connexion : l'API répond 401 (JSON), même si le client n'a pas envoyé « Accept: application/json » (image, navigateur) ;
        // le reste du site (console) renvoie vers sa page de connexion.
        $middleware->redirectGuestsTo(fn (Request $request) => $request->is('api/*') ? null : '/admin/login');
        $middleware->append(\App\Http\Middleware\EnTetesDeSecurite::class);
        $middleware->api(append: [\App\Http\Middleware\SetLocale::class]);
        $middleware->alias([
            'compte.actif' => \App\Http\Middleware\EnsureCompteActif::class,
            'permission' => \App\Http\Middleware\EnsurePermission::class,
            'token.limite' => \App\Http\Middleware\EnsureTokenLimite::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        // Messages du framework traduits dans la langue de l'utilisateur (le framework les écrit en anglais).
        $exceptions->render(fn (ThrottleRequestsException $e, Request $request) => $request->is('api/*')
            ? response()->json(['message' => __('Trop de tentatives. Réessayez dans une minute.'), 'code' => 'trop_de_tentatives'], 429, $e->getHeaders())
            : null);
        $exceptions->render(fn (AuthenticationException $e, Request $request) => $request->is('api/*')
            ? response()->json(['message' => __('Session expirée. Veuillez vous reconnecter.'), 'code' => 'non_authentifie'], 401)
            : null);
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );
    })->create();
