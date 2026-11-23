<?php

namespace App\Filament\Pages;

use App\Filament\Resources\PlanAbonnements\PlanAbonnementResource;
use App\Models\Abonnement;
use App\Models\ParametrePlateforme;
use App\Models\PlanAbonnement;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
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
            Action::make('moyensPaiement')
                ->label('Moyens de paiement')
                ->color('gray')
                ->icon(Heroicon::OutlinedBanknotes)
                ->modalHeading('Comment les entreprises paient leur abonnement')
                ->modalDescription('Ces informations s\'affichent dans l\'application (Réglages → Abonnement, et à la connexion quand l\'abonnement a expiré) et dans les e-mails de rappel.')
                ->fillForm(fn () => ParametrePlateforme::courant()->toArray())
                ->schema([
                    TextInput::make('momo_numero')->label('Numéro MTN MoMo')->tel()->maxLength(20),
                    TextInput::make('momo_titulaire')->label('Nom du titulaire MoMo')->maxLength(100),
                    TextInput::make('orange_numero')->label('Numéro Orange Money')->tel()->maxLength(20),
                    TextInput::make('orange_titulaire')->label('Nom du titulaire Orange Money')->maxLength(100),
                    TextInput::make('whatsapp')->label('WhatsApp pour recevoir les preuves de paiement')->tel()->maxLength(20)
                        ->helperText('Avec l\'indicatif, par exemple 237 6XX XX XX XX.'),
                    Textarea::make('instructions')->label('Précisions (facultatif)')->rows(3)->maxLength(1000)
                        ->helperText('Par exemple : « Abonnement prolongé sous 24 h après réception. »'),
                ])
                ->action(function (array $data) {
                    ParametrePlateforme::courant()->update($data);
                    Notification::make()->title('Moyens de paiement enregistrés')->success()->send();
                }),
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
            'paiement' => ParametrePlateforme::courant(),
            'recents' => Abonnement::query()->with(['plan', 'entreprise'])->latest('id')->limit(8)->get(),
        ];
    }
}
