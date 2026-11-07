<?php

namespace App\Console\Commands;

use App\Services\NotificationService;
use Illuminate\Console\Command;

class PurgerNotifications extends Command
{
    protected $signature = 'afristock:purger-notifications';

    protected $description = 'Supprime les notifications de plus de 90 jours';

    public function handle(NotificationService $notifications): int
    {
        $this->info($notifications->purger().' notification(s) supprimée(s).');

        return self::SUCCESS;
    }
}
