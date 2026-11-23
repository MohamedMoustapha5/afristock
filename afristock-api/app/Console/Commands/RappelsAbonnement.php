<?php

namespace App\Console\Commands;

use App\Services\NotificationService;
use Illuminate\Console\Command;

class RappelsAbonnement extends Command
{
    protected $signature = 'afristock:rappels-abonnement';

    protected $description = 'Prévient les gérants dont l\'abonnement se termine dans 7, 3, 1 ou 0 jour(s) (notification et e-mail)';

    public function handle(NotificationService $notifications): int
    {
        $this->info($notifications->abonnementsBientotFinis().' rappel(s) envoyé(s).');

        return self::SUCCESS;
    }
}
