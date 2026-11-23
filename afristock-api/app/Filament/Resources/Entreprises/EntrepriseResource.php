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
use Filament\Actions\ActionGroup;
use Filament\Actions\EditAction;
use Filament\Forms\Components\DatePicker;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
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

    protected static ?int $navigationSort = 2;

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

    public static function getEloquentQuery(): Builder
    {
        return parent::getEloquentQuery()->withCount('users')->with('abonnements.plan');
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->searchPlaceholder('Rechercher une entreprise')
            ->columns([
                // Sous le nom : la référence que l'entreprise indique en payant (AFS-00042). La recherche accepte l'un ou l'autre.
                TextColumn::make('nom')->label('Entreprise')->sortable()->weight('bold')
                    ->description(fn (Entreprise $e) => $e->referencePaiement())
                    ->searchable(query: fn (Builder $query, string $search) => $query->where(fn (Builder $q) => $q
                        ->whereRaw('LOWER(nom) LIKE ?', ['%'.mb_strtolower($search).'%'])
                        ->when(Entreprise::idDepuisReference($search), fn (Builder $q, int $id) => $q->orWhere('id', $id)))),
                TextColumn::make('adresse')->label('Ville')->placeholder('—')->limit(24),
                TextColumn::make('plan')->label('Plan')
                    ->state(fn (Entreprise $e) => $e->abonnementCourant()?->plan?->nom ?? '—'),
                TextColumn::make('utilisateurs')->label('Utilisateurs')
                    ->state(function (Entreprise $e) {
                        $max = $e->abonnementCourant()?->plan?->max_utilisateurs;

                        return $e->users_count.' / '.($max ?? '∞');
                    }),
                TextColumn::make('fin')->label('Échéance')
                    ->state(fn (Entreprise $e) => $e->abonnementCourant()?->date_fin?->format('d/m/Y') ?? '—'),
                TextColumn::make('statut_affiche')->label('Statut')->badge()
                    ->state(fn (Entreprise $e) => self::statutAffiche($e))
                    ->color(fn (string $state) => match ($state) {
                        'Actif' => 'success', 'Essai' => 'info', 'En retard' => 'warning', default => 'danger',
                    }),
                TextColumn::make('created_at')->label('Inscrite le')->date('d/m/Y')->sortable()->toggleable(isToggledHiddenByDefault: true),
                TextColumn::make('telephone')->label('Téléphone')->toggleable(isToggledHiddenByDefault: true),
            ])
            ->recordActions([
                // Un seul lien visible par ligne (comme sur la maquette) : le plus utile selon l'état du compte.
                self::actionReactiver()->link(),
                self::actionAbonnement()->label('Relancer')->icon(null)->link()
                    ->visible(fn (Entreprise $e) => ! $e->estSuspendue() && self::statutAffiche($e) === 'En retard'),
                EditAction::make()->label('Ouvrir')->icon(null)->link()
                    ->visible(fn (Entreprise $e) => ! $e->estSuspendue() && self::statutAffiche($e) !== 'En retard'),
                ActionGroup::make([
                    self::actionAbonnement(),
                    self::actionSuspendre(),
                    EditAction::make()->label('Modifier'),
                ])->label('Plus'),
            ]);
    }

    /** Statut vu par l'équipe : compte suspendu, sinon état de l'abonnement. */
    public static function statutAffiche(Entreprise $e): string
    {
        return $e->estSuspendue() ? 'Suspendu' : self::libelleAbonnement($e->abonnementCourant());
    }

    /** Entreprises dont l'abonnement courant (le plus récent) a ce statut. */
    public static function avecAbonnementStatut(Builder $query, string $statut): Builder
    {
        return $query->whereIn('id', Abonnement::query()
            ->whereIn('id', Abonnement::query()->selectRaw('MAX(id)')->groupBy('entreprise_id'))
            ->where('statut', $statut)->select('entreprise_id'));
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
