<?php

namespace App\Filament\Resources\Entreprises\Widgets;

use App\Filament\Resources\Entreprises\EntrepriseResource;
use App\Models\Entreprise;
use App\Models\User;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

/** Les quatre chiffres en tête de la liste des entreprises. */
class ChiffresEntreprises extends StatsOverviewWidget
{
    protected int|string|array $columnSpan = 'full';

    protected static bool $isLazy = false;

    protected function getColumns(): int
    {
        return 4;
    }

    protected function getStats(): array
    {
        $f = fn (int $n) => number_format($n, 0, ',', ' ');

        return [
            Stat::make('Entreprises actives', $f(Entreprise::where('statut', 'active')->count())),
            Stat::make("En période d'essai", $f(EntrepriseResource::avecAbonnementStatut(Entreprise::query()->where('statut', 'active'), 'essai')->count())),
            Stat::make('Suspendues', $f(Entreprise::where('statut', 'suspendue')->count())),
            Stat::make('Utilisateurs', $f(User::where('is_platform_admin', false)->count())),
        ];
    }
}