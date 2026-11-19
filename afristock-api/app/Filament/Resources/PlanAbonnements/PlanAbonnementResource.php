<?php

namespace App\Filament\Resources\PlanAbonnements;

use App\Filament\Resources\PlanAbonnements\Pages\ManagePlanAbonnements;
use App\Models\Abonnement;
use App\Models\PlanAbonnement;
use BackedEnum;
use Filament\Actions\CreateAction;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\TagsInput;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

/**
 * ADM-02 (plans et limites) et ADM-03 (durée de l'essai gratuit : plan « essai », champ « durée de l'essai »).
 * Une limite vide veut dire « illimité ».
 */
class PlanAbonnementResource extends Resource
{
    protected static ?string $model = PlanAbonnement::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedRectangleStack;

    protected static ?string $modelLabel = 'plan';

    protected static ?string $pluralModelLabel = 'plans d\'abonnement';

    protected static ?string $navigationLabel = 'Plans d\'abonnement';

    protected static ?string $recordTitleAttribute = 'nom';

    /** Le catalogue se gère depuis « Plans et abonnements » ; cette liste reste accessible par son adresse. */
    protected static bool $shouldRegisterNavigation = false;

    /** Champs du formulaire d'un plan (partagés avec l'écran « Plans et abonnements »). */
    public static function champs(): array
    {
        return [
            TextInput::make('code')->label('Code')->required()->maxLength(30)->alphaDash()->unique(ignoreRecord: true)
                ->disabled(fn (?PlanAbonnement $plan) => $plan !== null)
                ->helperText('Identifiant technique, non modifiable. Le plan « essai » est celui donné à chaque nouvelle inscription.'),
            TextInput::make('nom')->label('Nom affiché')->required()->maxLength(60),
            TextInput::make('prix_mensuel')->label('Prix mensuel')->numeric()->integer()->minValue(0)->default(0)->required()->suffix('FCFA'),
            TextInput::make('max_utilisateurs')->label('Utilisateurs maximum')->numeric()->integer()->minValue(1)->placeholder('Illimité'),
            TextInput::make('max_produits')->label('Produits maximum')->numeric()->integer()->minValue(1)->placeholder('Illimité'),
            TextInput::make('duree_essai_jours')->label('Durée de l\'essai gratuit')->numeric()->integer()->minValue(1)->maxValue(365)->suffix('jours')
                ->helperText('Seulement pour le plan d\'essai.'),
            TagsInput::make('fonctionnalites')->label('Fonctionnalités affichées')->placeholder('Ajouter une ligne')
                ->helperText('Lignes de texte affichées sur la carte du plan (facultatif).'),
            Toggle::make('actif')->label('Proposé aux entreprises')->default(true),
        ];
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components(self::champs());
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('id')
            ->columns([
                TextColumn::make('nom')->label('Plan')->weight('bold')->searchable(),
                TextColumn::make('code')->label('Code')->badge()->color('gray'),
                TextColumn::make('prix_mensuel')->label('Prix mensuel')->formatStateUsing(fn ($state) => number_format((int) $state, 0, ',', ' ').' FCFA'),
                TextColumn::make('max_utilisateurs')->label('Utilisateurs')->placeholder('Illimité'),
                TextColumn::make('max_produits')->label('Produits')->placeholder('Illimité'),
                TextColumn::make('duree_essai_jours')->label('Essai')->suffix(' jours')->placeholder('—'),
                TextColumn::make('entreprises')->label('Entreprises')
                    ->state(fn (PlanAbonnement $p) => Abonnement::where('plan_id', $p->id)->distinct('entreprise_id')->count('entreprise_id')),
                IconColumn::make('actif')->label('Actif')->boolean(),
            ])
            ->recordActions([
                EditAction::make()->label('Modifier'),
                // Un plan déjà utilisé, ou le plan d'essai, ne se supprime pas : on le désactive.
                DeleteAction::make()->label('Supprimer')
                    ->visible(fn (PlanAbonnement $p) => $p->code !== 'essai' && ! Abonnement::where('plan_id', $p->id)->exists()),
            ]);
    }

    public static function getPages(): array
    {
        return ['index' => ManagePlanAbonnements::route('/')];
    }
}
