<?php

namespace App\Services;

use App\Models\Paiement;
use App\Models\Remboursement;
use App\Models\User;
use App\Models\Vente;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * Argent réellement encaissé sur une période (VEN-06, RAP-03) : paiements pris à la vente
 * et remboursements de dettes reçus plus tard. Les ventes annulées sont exclues des deux.
 */
class EncaissementService
{
    /** @param bool $toutes `false` : seulement ce que l'utilisateur a lui-même encaissé */
    public function periode(User $user, Carbon $du, Carbon $au, bool $toutes): array
    {
        $ventes = fn () => Paiement::query()
            ->join('ventes', 'ventes.id', '=', 'paiements.vente_id')
            ->where('ventes.statut', '!=', Vente::ANNULEE)
            ->whereBetween('paiements.date', [$du, $au])
            ->when(! $toutes, fn ($q) => $q->where('ventes.user_id', $user->id));

        $remboursements = fn () => Remboursement::query()
            ->join('dettes', 'dettes.id', '=', 'remboursements.dette_id')
            ->join('ventes', 'ventes.id', '=', 'dettes.vente_id')
            ->where('ventes.statut', '!=', Vente::ANNULEE)
            ->whereBetween('remboursements.date', [$du, $au])
            ->when(! $toutes, fn ($q) => $q->where('remboursements.user_id', $user->id));

        $modesVentes = $ventes()->groupBy('paiements.mode')
            ->select('paiements.mode', DB::raw('SUM(paiements.montant) as montant'))->pluck('montant', 'mode');
        $modesRemb = $remboursements()->groupBy('remboursements.mode')
            ->select('remboursements.mode', DB::raw('SUM(remboursements.montant) as montant'))->pluck('montant', 'mode');

        $parMode = collect(Paiement::MODES)
            ->map(fn ($m) => [
                'mode' => $m,
                'libelle' => Paiement::libelle($m),
                'montant' => (int) (($modesVentes[$m] ?? 0) + ($modesRemb[$m] ?? 0)),
            ])
            ->filter(fn ($r) => $r['montant'] > 0)->values();

        $vendeursVentes = $ventes()->leftJoin('users', 'users.id', '=', 'ventes.user_id')
            ->groupBy('ventes.user_id', 'users.nom')
            ->select('ventes.user_id as uid', 'users.nom', DB::raw('SUM(paiements.montant) as montant'))->get();
        $vendeursRemb = $remboursements()->leftJoin('users', 'users.id', '=', 'remboursements.user_id')
            ->groupBy('remboursements.user_id', 'users.nom')
            ->select('remboursements.user_id as uid', 'users.nom', DB::raw('SUM(remboursements.montant) as montant'))->get();

        $parVendeur = $vendeursVentes->concat($vendeursRemb)->groupBy('uid')
            ->map(fn ($lignes) => ['vendeur' => $lignes->first()->nom ?? 'Inconnu', 'montant' => (int) $lignes->sum('montant')]);

        // Pour la clôture de caisse : combien chaque vendeur a encaissé, mode par mode.
        $croise = [];
        $groupes = [
            $ventes()->leftJoin('users', 'users.id', '=', 'ventes.user_id')->groupBy('ventes.user_id', 'users.nom', 'paiements.mode')
                ->select('ventes.user_id as uid', 'users.nom', 'paiements.mode', DB::raw('SUM(paiements.montant) as montant'))->get(),
            $remboursements()->leftJoin('users', 'users.id', '=', 'remboursements.user_id')->groupBy('remboursements.user_id', 'users.nom', 'remboursements.mode')
                ->select('remboursements.user_id as uid', 'users.nom', 'remboursements.mode', DB::raw('SUM(remboursements.montant) as montant'))->get(),
        ];
        foreach ($groupes as $lignes) {
            foreach ($lignes as $l) {
                $croise[$l->uid]['vendeur'] = $l->nom ?? 'Inconnu';
                $croise[$l->uid]['modes'][$l->mode] = ($croise[$l->uid]['modes'][$l->mode] ?? 0) + (int) $l->montant;
            }
        }
        $parVendeurMode = collect($croise)->map(fn ($v) => [
            'vendeur' => $v['vendeur'],
            'modes' => $v['modes'],
            'total' => array_sum($v['modes']),
        ])->sortByDesc('total')->values();

        return [
            'du' => $du->toDateString(),
            'au' => $au->toDateString(),
            'total' => (int) $parMode->sum('montant'),
            'dont_remboursements' => (int) $modesRemb->sum(),
            'par_mode' => $parMode,
            'par_vendeur' => $parVendeur->values(),
            'par_vendeur_mode' => $parVendeurMode,
        ];
    }
}
