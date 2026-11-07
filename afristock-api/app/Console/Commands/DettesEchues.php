<?php

namespace App\Console\Commands;

use App\Services\NotificationService;
use Illuminate\Console\Command;

class DettesEchues extends Command
{
    protected $signature = 'afristock:dettes-echues {--jours= : délai en jours (30 par défaut)}';

    protected $description = 'Crée une notification pour chaque dette ouverte devenue échue';

    public function handle(NotificationService $notifications): int
    {
        $jours = $this->option('jours') !== null ? (int) $this->option('jours') : null;
        $this->info($notifications->dettesEchues($jours).' notification(s) créée(s).');

        return self::SUCCESS;
    }
}
