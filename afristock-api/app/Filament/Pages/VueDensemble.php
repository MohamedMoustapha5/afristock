<?php

namespace App\Filament\Pages;

use BackedEnum;
use Filament\Pages\Dashboard;
use Filament\Support\Icons\Heroicon;
use Illuminate\Contracts\Support\Htmlable;

/** Page d'accueil de la console : « Vue d'ensemble » de la plateforme. */
class VueDensemble extends Dashboard
{
    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedHome;

    protected static ?string $navigationLabel = "Vue d'ensemble";

    protected static ?string $title = "Vue d'ensemble";

    protected static ?int $navigationSort = 1;

    public function getSubheading(): string|Htmlable|null
    {
        return 'La plateforme AfriStock en un coup d’œil';
    }
}
