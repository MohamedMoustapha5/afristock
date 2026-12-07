<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// Notifications : dettes échues et fins d'abonnement chaque matin (heure du Cameroun), purge des anciennes notifications chaque nuit.
Schedule::command('afristock:dettes-echues')->dailyAt('08:00')->timezone('Africa/Douala');
Schedule::command('afristock:rappels-abonnement')->dailyAt('08:05')->timezone('Africa/Douala');
Schedule::command('afristock:verifier-paiements-abonnement')->everyFiveMinutes()->withoutOverlapping();
Schedule::command('afristock:purger-notifications')->dailyAt('03:00')->timezone('Africa/Douala');
