<?php

namespace App\Filament\Pages;

use App\Filament\Resources\PlanAbonnements\PlanAbonnementResource;
use App\Models\Abonnement;
use App\Models\PlanAbonnement;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Notifications\Notification;
use Filament\Pages\Page;
use Filament\Support\Icons\Heroicon;
use Illuminate\Contracts\Support\Htmlable;

/** ADM-02 / ADM-03 : formules commerciales, limites et abonnements récents (écran « Plans et abonnements »). */
class PlansEtAbonnements extends Page
{
    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedRectangleStack;

    protected static ?string $navigationLabel = 'Plans et abonnements';

    protected static ?string $title = 'Plans et abonnements';

    protected static ?string $slug = 'plans';

    protected static ?int $navigationSort = 3;

    protected string $view = 'filament.pages.plans-abonnements';

    public function getSubheading(): string|Htmlable|null
    {
        return 'Formules commerciales, limites et abonnements en cours';
    }

    protected function getHeaderActions(): array
    {
        return [
            Action::make('nouveauPlan')
                ->label('Nouveau plan')
                ->schema(PlanAbonnementResource::champs())
                ->action(function (array $data) {
                    PlanAbonnement::create($data);
                    Notification::make()->title('Plan créé')->success()->send();
                }),
        ];
    }

    /** Ouvre le formulaire d'un plan (modifier le prix, les limites ou le rendre indisponible). */
    public function modifierPlanAction(): Action
    {
        return Action::make('modifierPlan')
            ->label('Modifier le plan')
            ->color('gray')
            ->modalHeading(fn (array $arguments) => 'Modifier « '.PlanAbonnement::find($arguments['plan'])?->nom.' »')
            ->fillForm(fn (array $arguments) => PlanAbonnement::findOrFail($arguments['plan'])->toArray())
            ->schema(PlanAbonnementResource::champs())
            ->action(function (array $data, array $arguments) {
                PlanAbonnement::findOrFail($arguments['plan'])->update($data);
                Notification::make()->title('Plan mis à jour')->success()->send();
            });
    }

    protected function getViewData(): array
    {
        $plans = PlanAbonnement::where('actif', true)->where('code', '!=', 'essai')->orderBy('prix_mensuel')->orderBy('id')->get();
        // Le plan du milieu est mis en avant comme « Populaire » : celui qui compte le plus d'entreprises.
        $comptes = Abonnement::query()->selectRaw('plan_id, COUNT(DISTINCT entreprise_id) as n')->groupBy('plan_id')->pluck('n', 'plan_id');
        $populaire = $plans->sortByDesc(fn ($p) => $comptes[$p->id] ?? 0)->first()?->id;

        return [
            'plans' => $plans,
            'populaire' => ($comptes[$populaire] ?? 0) > 0 ? $populaire : null,
            'recents' => Abonnement::query()->with(['plan', 'entreprise'])->latest('id')->limit(8)->get(),
        ];
    }
}
