<?php

namespace App\Filament\Resources\Entreprises\Pages;

use App\Filament\Resources\Entreprises\EntrepriseResource;
use App\Filament\Resources\Entreprises\Widgets\ChiffresEntreprises;
use Filament\Resources\Pages\ManageRecords;
use Filament\Schemas\Components\Tabs\Tab;
use Illuminate\Contracts\Support\Htmlable;
use Illuminate\Database\Eloquent\Builder;

class ManageEntreprises extends ManageRecords
{
    protected static string $resource = EntrepriseResource::class;

    public function getHeading(): string|Htmlable
    {
        return 'Entreprises clientes';
    }

    public function getSubheading(): string|Htmlable|null
    {
        return 'Suivi des comptes, abonnements et statuts';
    }

    protected function getHeaderWidgets(): array
    {
        return [ChiffresEntreprises::class];
    }

    public function getTabs(): array
    {
        return [
            'toutes' => Tab::make('Toutes'),
            'essai' => Tab::make('Essai')->modifyQueryUsing(fn (Builder $query) => EntrepriseResource::avecAbonnementStatut($query, 'essai')),
            'actives' => Tab::make('Actives')->modifyQueryUsing(fn (Builder $query) => $query->where('statut', 'active')),
            'suspendues' => Tab::make('Suspendues')->modifyQueryUsing(fn (Builder $query) => $query->where('statut', 'suspendue')),
        ];
    }
}