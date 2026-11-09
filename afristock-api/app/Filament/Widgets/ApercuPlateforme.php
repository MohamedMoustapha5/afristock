<?php

namespace App\Filament\Widgets;

use App\Models\Abonnement;
use App\Models\Entreprise;
use App\Models\Vente;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

/** Vue d'ensemble de la plateforme pour l'équipe AfriStock. */
class ApercuPlateforme extends StatsOverviewWidget
{
    protected ?string $heading = 'Plateforme';

    protected function getStats(): array
    {
        $actives = Entreprise::where('statut', 'active')->count();
        $suspendues = Entreprise::where('statut', 'suspendue')->count();

        // Dernier abonnement de chaque entreprise : celui qui compte.
        $courants = Abonnement::query()
            ->whereIn('id', Abonnement::query()->selectRaw('MAX(id)')->groupBy('entreprise_id'))
            ->get();
        $essais = $courants->filter(fn (Abonnement $a) => $a->statut === 'essai' && $a->donneAcces())->count();
        $payants = $courants->filter(fn (Abonnement $a) => $a->statut === 'actif' && $a->donneAcces())->count();
        $bientot = $courants->filter(fn (Abonnement $a) => $a->donneAcces() && $a->date_fin->lte(today()->addDays(7)))->count();
        $expires = $courants->filter(fn (Abonnement $a) => ! $a->donneAcces())->count();

        $ventes30 = Vente::withoutGlobalScopes()->where('statut', '!=', Vente::ANNULEE)->where('date', '>=', now()->subDays(30));

        return [
            Stat::make('Entreprises actives', $actives)->description($suspendues.' suspendue(s)')->color('success'),
            Stat::make('Abonnements payants', $payants)->description($essais.' en essai gratuit')->color('info'),
            Stat::make('Expirent sous 7 jours', $bientot)->description($expires.' déjà expiré(s)')->color($bientot > 0 ? 'warning' : 'gray'),
            Stat::make('Ventes (30 jours)', number_format((clone $ventes30)->count(), 0, ',', ' '))
                ->description(number_format((int) (clone $ventes30)->sum('total'), 0, ',', ' ').' FCFA')->color('primary'),
        ];
    }
}
