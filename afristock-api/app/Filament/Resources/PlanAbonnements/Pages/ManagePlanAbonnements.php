<?php

namespace App\Filament\Resources\PlanAbonnements\Pages;

use App\Filament\Resources\PlanAbonnements\PlanAbonnementResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManagePlanAbonnements extends ManageRecords
{
    protected static string $resource = PlanAbonnementResource::class;

    protected function getHeaderActions(): array
    {
        return [
            CreateAction::make(),
        ];
    }
}
