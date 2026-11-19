<?php

namespace App\Filament\Pages;

use App\Models\Entreprise;
use App\Models\MouvementStock;
use App\Models\Remboursement;
use App\Models\Vente;
use BackedEnum;
use Filament\Pages\Page;
use Filament\Support\Icons\Heroicon;
use Illuminate\Contracts\Support\Htmlable;
use Illuminate\Support\Carbon;

/** Statistiques d'usage de la plateforme sur les 30 derniers jours (écran « Statistiques d'usage » de la maquette). */
class StatistiquesUsage extends Page
{
    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedChartBar;

    protected static ?string $navigationLabel = "Statistiques d'usage";

    protected static ?string $title = "Statistiques d'usage";

    protected static ?string $slug = 'statistiques';

    protected static ?int $navigationSort = 4;

    protected string $view = 'filament.pages.statistiques-usage';

    public function getSubheading(): string|Htmlable|null
    {
        return 'Activité de la plateforme sur les 30 derniers jours';
    }

    /** Évolution en % entre deux valeurs ; `null` sans référence. */
    private static function variation(float|int $actuel, float|int $avant): ?float
    {
        return $avant > 0 ? round(($actuel - $avant) / $avant * 100) : null;
    }

    private static function ventes(Carbon $du, Carbon $au)
    {
        return Vente::withoutGlobalScopes()->where('statut', '!=', Vente::ANNULEE)->whereBetween('date', [$du, $au]);
    }

    /** Part (en %) des entreprises actives qui ont enregistré au moins une vente sur la période. */
    private static function activation(Carbon $du, Carbon $au): int
    {
        $total = Entreprise::where('statut', 'active')->count();
        if ($total === 0) {
            return 0;
        }

        return (int) round(self::ventes($du, $au)->distinct('entreprise_id')->count('entreprise_id') / $total * 100);
    }

    protected function getViewData(): array
    {
        $fin = now();
        $debut = now()->subDays(30);
        $debutAvant = now()->subDays(60);

        $actives = Entreprise::where('statut', 'active')->count();
        $nouvelles = Entreprise::where('created_at', '>=', $debut)->count();

        $nb = self::ventes($debut, $fin)->count();
        $nbAvant = self::ventes($debutAvant, $debut)->count();
        $ca = (int) self::ventes($debut, $fin)->sum('total');
        $caAvant = (int) self::ventes($debutAvant, $debut)->sum('total');
        $activation = self::activation($debut, $fin);
        $activationAvant = self::activation($debutAvant, $debut);

        // Ventes par semaine : 4 tranches de 7 jours, de la plus ancienne à la plus récente.
        $semaines = [];
        for ($i = 3; $i >= 0; $i--) {
            $semaines[] = ['libelle' => 'Sem. '.(4 - $i), 'valeur' => self::ventes(now()->subDays(($i + 1) * 7), now()->subDays($i * 7))->count()];
        }
        $maxSemaine = max(1, max(array_column($semaines, 'valeur')));

        // Répartition des entreprises par type d'activité.
        $types = ['boutique' => 'Boutiques', 'quincaillerie' => 'Quincailleries', 'boulangerie' => 'Boulangeries'];
        $parType = Entreprise::query()->selectRaw('type_activite, COUNT(*) as n')->groupBy('type_activite')->pluck('n', 'type_activite');
        $totalEntreprises = max(1, (int) $parType->sum());
        $repartition = [];
        foreach ($types as $code => $libelle) {
            $repartition[] = ['libelle' => $libelle, 'pct' => (int) round(($parType[$code] ?? 0) / $totalEntreprises * 100)];
        }
        $reste = $totalEntreprises - collect(array_keys($types))->sum(fn ($c) => $parType[$c] ?? 0);
        $repartition[] = ['libelle' => 'Autres PME', 'pct' => (int) round($reste / $totalEntreprises * 100)];
        usort($repartition, fn ($x, $y) => $y['pct'] <=> $x['pct']);

        // Fonctions les plus utilisées, en part du nombre total d'opérations.
        $fonctions = [
            'Enregistrer une vente' => $nb,
            'Entrée de stock' => MouvementStock::withoutGlobalScopes()->where('type', MouvementStock::ENTREE)->where('date', '>=', $debut)->count(),
            'Remboursement de dette' => Remboursement::withoutGlobalScopes()->where('created_at', '>=', $debut)->count(),
            'Ajustement de stock' => MouvementStock::withoutGlobalScopes()->whereIn('type', [MouvementStock::AJUSTEMENT, MouvementStock::CASSE])->where('date', '>=', $debut)->count(),
        ];
        $totalFonctions = max(1, array_sum($fonctions));
        arsort($fonctions);

        $fmt = fn ($n) => number_format((int) $n, 0, ',', ' ');
        $pct = fn (?float $v, string $suffixe = ' %') => $v === null ? '—' : ($v >= 0 ? '+' : '').$v.$suffixe;

        return [
            'cartes' => [
                ['libelle' => 'Entreprises actives', 'valeur' => $fmt($actives), 'detail' => $nouvelles.($nouvelles > 1 ? ' nouvelles' : ' nouvelle').' sur 30 jours'],
                ['libelle' => 'Ventes enregistrées', 'valeur' => $fmt($nb), 'detail' => $pct(self::variation($nb, $nbAvant))],
                ['libelle' => "Chiffre d'affaires traité", 'valeur' => $fmt($ca).' F', 'detail' => $pct(self::variation($ca, $caAvant))],
                ['libelle' => "Taux d'activation", 'valeur' => $activation.' %', 'detail' => ($activation - $activationAvant >= 0 ? '+' : '').($activation - $activationAvant).' pts'],
            ],
            'semaines' => $semaines,
            'maxSemaine' => $maxSemaine,
            'repartition' => $repartition,
            'fonctions' => collect($fonctions)->map(fn ($n, $l) => ['libelle' => $l, 'pct' => (int) round($n / $totalFonctions * 100)])->values()->all(),
        ];
    }
}
