<?php

namespace App\Providers;

use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // Connexion : 5 essais par minute pour un même identifiant depuis une même adresse, 20 par adresse.
        // (Un attaquant ne peut ainsi pas deviner un mot de passe, ni bloquer un compte depuis une autre adresse.)
        RateLimiter::for('connexion', fn (Request $request) => [
            Limit::perMinute(20)->by('ip:'.$request->ip()),
            Limit::perMinute(5)->by('id:'.mb_strtolower((string) $request->input('identifiant')).'|'.$request->ip()),
        ]);
    }
}
