<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Client;
use App\Models\Dette;
use App\Models\Produit;
use App\Models\Vente;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/** DAS-01, DAS-02, DAS-04 : indicateurs du jour, courbe du chiffre d'affaires, meilleurs produits. */
class DashboardController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $request->validate(['jours' => ['nullable', 'integer', 'in:7,30']]);
        $jours = (int) $request->query('jours', 7);
        $user = $request->user();

        $voirToutes = $user->aPermission('ventes.voir_toutes');
        $ventes = fn () => Vente::query()
            ->where('statut', '!=', Vente::ANNULEE)
            ->when(! $voirToutes, fn ($q) => $q->where('user_id', $user->id));

        $aujourdhui = today();
        $debut = $aujourdhui->copy()->subDays($jours - 1);
        $debutPrecedent = $debut->copy()->subDays($jours);

        // Chiffre d'affaires et nombre de ventes par jour, sur la période et la période précédente.
        $parJour = $ventes()
            ->whereBetween('date', [$debutPrecedent->copy()->startOfDay(), $aujourdhui->copy()->endOfDay()])
            ->groupBy(DB::raw('DATE(date)'))
            ->select(DB::raw('DATE(date) as jour'), DB::raw('SUM(total) as ca'), DB::raw('COUNT(*) as nb'))
            ->get()
            ->mapWithKeys(fn ($l) => [Carbon::parse($l->jour)->toDateString() => ['ca' => (int) $l->ca, 'nb' => (int) $l->nb]]);

        $serie = [];
        for ($d = $debut->copy(); $d->lte($aujourdhui); $d->addDay()) {
            $k = $d->toDateString();
            $serie[] = ['date' => $k, 'ca' => $parJour[$k]['ca'] ?? 0, 'nombre_ventes' => $parJour[$k]['nb'] ?? 0];
        }

        $caPeriode = array_sum(array_column($serie, 'ca'));
        $caPrecedent = 0;
        for ($d = $debutPrecedent->copy(); $d->lt($debut); $d->addDay()) {
            $caPrecedent += $parJour[$d->toDateString()]['ca'] ?? 0;
        }

        $jour = $parJour[$aujourdhui->toDateString()] ?? ['ca' => 0, 'nb' => 0];
        $hier = $parJour[$aujourdhui->copy()->subDay()->toDateString()] ?? ['ca' => 0, 'nb' => 0];

        $reponse = [
            'portee' => $voirToutes ? 'entreprise' : 'moi',
            'aujourdhui' => [
                'chiffre_affaires' => $jour['ca'],
                'nombre_ventes' => $jour['nb'],
                'panier_moyen' => $jour['nb'] > 0 ? intdiv($jour['ca'], $jour['nb']) : 0,
                'chiffre_affaires_hier' => $hier['ca'],
                'variation_pct' => $this->variation($jour['ca'], $hier['ca']),
            ],
            'periode' => [
                'jours' => $jours,
                'chiffre_affaires' => $caPeriode,
                'chiffre_affaires_precedent' => $caPrecedent,
                'variation_pct' => $this->variation($caPeriode, $caPrecedent),
                'serie' => $serie,
            ],
            'top_produits' => $this->topProduits($ventes(), $debut),
        ];

        if ($user->aPermission('clients.voir') || $user->aPermission('clients.gerer')) {
            $ouvertes = Dette::where('statut', Dette::OUVERTE);
            $reponse['dettes'] = [
                'total_du' => (int) (clone $ouvertes)->sum('reste_a_payer'),
                'nombre_debiteurs' => (clone $ouvertes)->distinct('client_id')->count('client_id'),
                // À relancer : échéance dépassée, ou achat plus ancien que le délai réglé dans les Paramètres.
                'echues' => Dette::echues()->count(),
            ];
            $reponse['clients'] = ['nombre' => Client::count()];
        }

        if ($user->aPermission('produits.voir') || $user->aPermission('produits.gerer')) {
            $reponse['stock'] = [
                'produits' => Produit::actifs()->count(),
                'quantite_totale' => (float) Produit::actifs()->sum('stock_actuel'),
                'valeur' => (int) round((float) Produit::actifs()->sum(DB::raw('stock_actuel * prix_achat'))),
                'ruptures' => Produit::actifs()->where('stock_actuel', '<=', 0)->count(),
                'bas' => Produit::actifs()->where('stock_actuel', '>', 0)->where('seuil_alerte', '>', 0)
                    ->whereColumn('stock_actuel', '<=', 'seuil_alerte')->count(),
            ];
        }

        return response()->json($reponse);
    }

    /** Variation en % par rapport à la référence ; `null` quand la référence est nulle (pas de pourcentage sensé). */
    private function variation(int $actuel, int $reference): ?float
    {
        return $reference > 0 ? round(($actuel - $reference) / $reference * 100, 1) : null;
    }

    private function topProduits($ventes, Carbon $debut): array
    {
        return DB::table('lignes_vente')
            ->joinSub($ventes->where('date', '>=', $debut->copy()->startOfDay())->select('id', 'sous_total', 'remise'), 'v', 'v.id', '=', 'lignes_vente.vente_id')
            ->groupBy('lignes_vente.designation', 'lignes_vente.unite')
            ->orderByDesc(DB::raw('SUM(lignes_vente.total * 1.0 * (v.sous_total - v.remise) / CASE WHEN v.sous_total = 0 THEN 1 ELSE v.sous_total END)'))
            ->limit(5)
            ->select('lignes_vente.designation', 'lignes_vente.unite',
                DB::raw('SUM(lignes_vente.quantite) as quantite'), DB::raw('ROUND(SUM(lignes_vente.total * 1.0 * (v.sous_total - v.remise) / CASE WHEN v.sous_total = 0 THEN 1 ELSE v.sous_total END)) as chiffre_affaires'))
            ->get()
            ->map(fn ($l) => [
                'designation' => $l->designation,
                'unite' => $l->unite,
                'quantite' => (float) $l->quantite,
                'chiffre_affaires' => (int) $l->chiffre_affaires,
            ])->all();
    }
}
