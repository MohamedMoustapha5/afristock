<?php

namespace App\Filament\Resources\Entreprises;

use App\Filament\Resources\Entreprises\Pages\ManageEntreprises;
use App\Models\Abonnement;
use App\Models\Entreprise;
use App\Models\JournalActivite;
use App\Models\PlanAbonnement;
use App\Models\Produit;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\EditAction;
use Filament\Forms\Components\DatePicker;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

/**
 * ADM-01 : les entreprises clientes. On ne les supprime jamais depuis la console (tout leur historique serait perdu) :
 * on les suspend, ce qui bloque immédiatement l'accès de leurs utilisateurs.
 */
class EntrepriseResource extends Resource
{
    protected static ?string $model = Entreprise::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedBuildingStorefront;

    protected static ?string $modelLabel = 'entreprise';

    protected static ?string $pluralModelLabel = 'entreprises';

    protected static ?string $navigationLabel = 'Entreprises';

    protected static ?string $recordTitleAttribute = 'nom';

    public static function canCreate(): bool
    {
        return false; // une entreprise se crée depuis l'application (inscription)
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('nom')->label('Nom')->required()->maxLength(150),
            TextInput::make('telephone')->label('Téléphone')->maxLength(20),
            TextInput::make('adresse')->label('Adresse')->maxLength(255),
            TextInput::make('niu')->label('NIU')->maxLength(50),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->modifyQueryUsing(fn (Builder $query) => $query->withCount('users')->with('abonnements.plan'))
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('nom')->label('Entreprise')->searchable()->sortable()->weight('bold'),
                TextColumn::make('statut')->label('Compte')->badge()
                    ->formatStateUsing(fn (string $state) => $state === 'suspendue' ? 'Suspendue' : 'Active')
                    ->color(fn (string $state) => $state === 'suspendue' ? 'danger' : 'success'),
                TextColumn::make('plan')->label('Plan')
                    ->state(fn (Entreprise $e) => $e->abonnementCourant()?->plan?->nom ?? '—'),
                TextColumn::make('abonnement')->label('Abonnement')->badge()
                    ->state(fn (Entreprise $e) => self::libelleAbonnement($e->abonnementCourant()))
                    ->color(fn (Entreprise $e) => self::couleurAbonnement($e->abonnementCourant())),
                TextColumn::make('fin')->label('Fin le')
                    ->state(fn (Entreprise $e) => $e->abonnementCourant()?->date_fin?->format('d/m/Y') ?? '—'),
                TextColumn::make('users_count')->label('Utilisateurs')->sortable(),
                TextColumn::make('produits')->label('Produits')
                    ->state(fn (Entreprise $e) => Produit::withoutGlobalScopes()->where('entreprise_id', $e->id)->where('actif', true)->count()),
                TextColumn::make('telephone')->label('Téléphone')->toggleable(isToggledHiddenByDefault: true),
                TextColumn::make('created_at')->label('Inscrite le')->date('d/m/Y')->sortable(),
            ])
            ->filters([
                SelectFilter::make('statut')->label('Compte')->options(['active' => 'Active', 'suspendue' => 'Suspendue']),
            ])
            ->recordActions([
                self::actionAbonnement(),
                self::actionSuspendre(),
                self::actionReactiver(),
                EditAction::make()->label('Modifier'),
            ]);
    }

    public static function getPages(): array
    {
        return ['index' => ManageEntreprises::route('/')];
    }

    public static function libelleAbonnement(?Abonnement $a): string
    {
        if (! $a) {
            return 'Aucun';
        }
        if (! $a->donneAcces()) {
            return 'Expiré';
        }

        return match ($a->statut) {
            'essai' => 'Essai',
            'en_retard' => 'En retard',
            default => 'Actif',
        };
    }

    public static function couleurAbonnement(?Abonnement $a): string
    {
        return match (self::libelleAbonnement($a)) {
            'Actif' => 'success',
            'Essai' => 'info',
            'En retard' => 'warning',
            default => 'danger',
        };
    }

    private static function actionSuspendre(): Action
    {
        return Action::make('suspendre')
            ->label('Suspendre')
            ->icon(Heroicon::OutlinedPauseCircle)
            ->color('danger')
            ->visible(fn (Entreprise $e) => ! $e->estSuspendue())
            ->requiresConfirmation()
            ->modalHeading(fn (Entreprise $e) => 'Suspendre « '.$e->nom.' » ?')
            ->modalDescription('Tous ses utilisateurs sont déconnectés et ne peuvent plus se reconnecter tant que le compte est suspendu. Aucune donnée n\'est supprimée.')
            ->action(function (Entreprise $e) {
                $e->update(['statut' => 'suspendue']);
                self::journaliser($e, 'entreprise_suspendue');
                Notification::make()->title('Entreprise suspendue')->success()->send();
            });
    }

    private static function actionReactiver(): Action
    {
        return Action::make('reactiver')
            ->label('Réactiver')
            ->icon(Heroicon::OutlinedPlayCircle)
            ->color('success')
            ->visible(fn (Entreprise $e) => $e->estSuspendue())
            ->requiresConfirmation()
            ->modalHeading(fn (Entreprise $e) => 'Réactiver « '.$e->nom.' » ?')
            ->action(function (Entreprise $e) {
                $e->update(['statut' => 'active']);
                self::journaliser($e, 'entreprise_reactivee');
                Notification::make()->title('Entreprise réactivée')->success()->send();
            });
    }

    /** ADM-02 : changer de plan, prolonger ou corriger l'abonnement en cours. */
    private static function actionAbonnement(): Action
    {
        return Action::make('abonnement')
            ->label('Abonnement')
            ->icon(Heroicon::OutlinedCreditCard)
            ->modalHeading(fn (Entreprise $e) => 'Abonnement de « '.$e->nom.' »')
            ->fillForm(function (Entreprise $e) {
                $a = $e->abonnementCourant();

                return [
                    'plan_id' => $a?->plan_id,
                    'statut' => $a?->statut ?? 'actif',
                    'date_fin' => $a?->date_fin?->toDateString() ?? today()->addMonth()->toDateString(),
                    'mode_paiement' => $a?->mode_paiement,
                ];
            })
            ->schema([
                Select::make('plan_id')->label('Plan')->required()
                    ->options(fn () => PlanAbonnement::where('actif', true)->orderBy('id')->pluck('nom', 'id')),
                Select::make('statut')->label('Statut')->required()->options([
                    'essai' => 'Essai', 'actif' => 'Actif', 'en_retard' => 'En retard de paiement',
                    'suspendu' => 'Suspendu', 'expire' => 'Expiré', 'resilie' => 'Résilié',
                ]),
                DatePicker::make('date_fin')->label('Valable jusqu\'au')->required()->native(false)->displayFormat('d/m/Y'),
                TextInput::make('mode_paiement')->label('Mode de paiement (facultatif)')->maxLength(40),
            ])
            ->action(function (Entreprise $e, array $data) {
                $a = $e->abonnementCourant();
                if ($a) {
                    $a->update($data);
                } else {
                    Abonnement::create($data + ['entreprise_id' => $e->id, 'date_debut' => today()]);
                }
                self::journaliser($e, 'abonnement_modifie', ['plan_id' => $data['plan_id'], 'statut' => $data['statut'], 'date_fin' => $data['date_fin']]);
                Notification::make()->title('Abonnement mis à jour')->success()->send();
            });
    }

    private static function journaliser(Entreprise $e, string $action, array $details = []): void
    {
        JournalActivite::create([
            'entreprise_id' => $e->id,
            'user_id' => auth()->id(),
            'action' => $action,
            'entite' => 'entreprise',
            'details' => ['par_administrateur' => true] + $details,
        ]);
    }
}
