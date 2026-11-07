<?php

namespace App\Services;

use App\Models\Dette;
use App\Models\Produit;
use App\Models\User;
use App\Models\Vente;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * Construit les rapports (RAP-01 à RAP-03). Chaque rapport renvoie :
 *  - `donnees` : ce que l'application affiche ;
 *  - `sections` : les mêmes chiffres sous forme de tableaux, pour les exports PDF et Excel.
 * Une colonne est [libellé, type] avec type = texte | fcfa | nombre.
 */
class RapportService
{
    public function __construct(private readonly EncaissementService $encaissements) {}

    /** RAP-01 : ventes de la période (annulées exclues des totaux, listées dans le détail). */
    public function ventes(Carbon $du, Carbon $au): array
    {
        $valides = fn () => Vente::query()->where('ventes.statut', '!=', Vente::ANNULEE)->whereBetween('ventes.date', [$du, $au]);

        $t = $valides()->selectRaw('COUNT(*) as nb, COALESCE(SUM(ventes.total),0) as ca, COALESCE(SUM(ventes.tva),0) as tva, COALESCE(SUM(ventes.remise),0) as remises, COALESCE(SUM(ventes.montant_paye),0) as paye')->first();
        $nb = (int) $t->nb;
        $ca = (int) $t->ca;

        $parJour = $valides()->groupBy(DB::raw('DATE(ventes.date)'))->orderBy(DB::raw('DATE(ventes.date)'))
            ->select(DB::raw('DATE(ventes.date) as jour'), DB::raw('COUNT(*) as nb'), DB::raw('SUM(ventes.total) as ca'))->get()
            ->map(fn ($l) => ['date' => Carbon::parse($l->jour)->toDateString(), 'nombre_ventes' => (int) $l->nb, 'chiffre_affaires' => (int) $l->ca])->all();

        $parVendeur = $valides()->leftJoin('users', 'users.id', '=', 'ventes.user_id')
            ->groupBy('ventes.user_id', 'users.nom')->orderByDesc(DB::raw('SUM(ventes.total)'))
            ->select('users.nom', DB::raw('COUNT(*) as nb'), DB::raw('SUM(ventes.total) as ca'))->get()
            ->map(fn ($l) => ['vendeur' => $l->nom ?? 'Inconnu', 'nombre_ventes' => (int) $l->nb, 'chiffre_affaires' => (int) $l->ca])->all();

        $parProduit = DB::table('lignes_vente')
            ->joinSub($valides()->select('ventes.id'), 'v', 'v.id', '=', 'lignes_vente.vente_id')
            ->groupBy('lignes_vente.designation', 'lignes_vente.unite')->orderByDesc(DB::raw('SUM(lignes_vente.total)'))->limit(50)
            ->select('lignes_vente.designation', 'lignes_vente.unite', DB::raw('SUM(lignes_vente.quantite) as quantite'), DB::raw('SUM(lignes_vente.total) as ca'))->get()
            ->map(fn ($l) => ['designation' => $l->designation, 'unite' => $l->unite, 'quantite' => (float) $l->quantite, 'chiffre_affaires' => (int) $l->ca])->all();

        $annulees = Vente::query()->where('statut', Vente::ANNULEE)->whereBetween('date', [$du, $au])->count();

        $detail = Vente::query()->with(['client:id,nom', 'vendeur:id,nom'])->whereBetween('date', [$du, $au])->orderBy('date')->orderBy('id')->get();
        $libelles = [Vente::SOLDEE => 'Soldée', Vente::PARTIELLE => 'Partielle', Vente::IMPAYEE => 'Impayée', Vente::ANNULEE => 'Annulée'];

        $lignes = $detail->map(fn (Vente $v) => [
            $v->numero, $v->date->format('d/m/Y H:i'), $v->client?->nom ?? 'Client de passage', $v->vendeur?->nom ?? '—',
            $v->total, $v->tva, $v->montant_paye, $v->estAnnulee() ? 0 : $v->resteAPayer(), $libelles[$v->statut] ?? $v->statut,
        ])->all();

        $actives = $detail->reject(fn (Vente $v) => $v->estAnnulee());

        return [
            'donnees' => [
                'du' => $du->toDateString(), 'au' => $au->toDateString(),
                'nombre_ventes' => $nb, 'chiffre_affaires' => $ca, 'tva' => (int) $t->tva, 'remises' => (int) $t->remises,
                'encaisse_sur_ventes' => (int) $t->paye, 'panier_moyen' => $nb > 0 ? intdiv($ca, $nb) : 0, 'ventes_annulees' => $annulees,
                'par_jour' => $parJour, 'par_vendeur' => $parVendeur, 'par_produit' => $parProduit,
            ],
            'titre' => 'Rapport des ventes',
            'periode' => $this->libellePeriode($du, $au),
            'sections' => [
                [
                    'titre' => 'Détail des ventes',
                    'colonnes' => [
                        ['Facture', 'texte'], ['Date', 'texte'], ['Client', 'texte'], ['Vendeur', 'texte'],
                        ['Total TTC', 'fcfa'], ['TVA incluse', 'fcfa'], ['Payé', 'fcfa'], ['Reste à payer', 'fcfa'], ['Statut', 'texte'],
                    ],
                    'lignes' => $lignes,
                    'total' => ['Total (hors ventes annulées)', '', '', '', $actives->sum('total'), $actives->sum('tva'), $actives->sum('montant_paye'), $actives->sum(fn ($v) => $v->resteAPayer()), ''],
                ],
                [
                    'titre' => 'Par produit',
                    'colonnes' => [['Produit', 'texte'], ['Unité', 'texte'], ['Quantité', 'nombre'], ["Chiffre d'affaires", 'fcfa']],
                    'lignes' => array_map(fn ($p) => [$p['designation'], $p['unite'], $p['quantite'], $p['chiffre_affaires']], $parProduit),
                ],
                [
                    'titre' => 'Par vendeur',
                    'colonnes' => [['Vendeur', 'texte'], ['Ventes', 'nombre'], ["Chiffre d'affaires", 'fcfa']],
                    'lignes' => array_map(fn ($p) => [$p['vendeur'], $p['nombre_ventes'], $p['chiffre_affaires']], $parVendeur),
                ],
            ],
        ];
    }

    /** RAP-02 : état du stock et valeur du stock. */
    public function stock(): array
    {
        $produits = Produit::actifs()->with('categorie:id,nom')->orderBy('nom')->get();

        $lignes = $produits->map(fn (Produit $p) => [
            'id' => $p->id, 'nom' => $p->nom, 'categorie' => $p->categorie?->nom, 'unite' => $p->unite,
            'stock' => (float) $p->stock_actuel, 'seuil_alerte' => (float) $p->seuil_alerte, 'etat' => $p->etat(),
            'prix_achat' => (int) $p->prix_achat, 'prix_vente' => (int) $p->prix_vente,
            'valeur_achat' => (int) round(max(0, (float) $p->stock_actuel) * $p->prix_achat),
            'valeur_vente' => (int) round(max(0, (float) $p->stock_actuel) * $p->prix_vente),
        ]);

        $resume = [
            'produits' => $lignes->count(),
            'ruptures' => $lignes->where('etat', 'rupture')->count(),
            'bas' => $lignes->where('etat', 'bas')->count(),
            'valeur_achat' => (int) $lignes->sum('valeur_achat'),
            'valeur_vente' => (int) $lignes->sum('valeur_vente'),
        ];
        $resume['marge_potentielle'] = $resume['valeur_vente'] - $resume['valeur_achat'];

        $etats = ['ok' => 'Normal', 'bas' => 'Stock bas', 'rupture' => 'Rupture'];

        return [
            'donnees' => $resume + ['produits_detail' => $lignes->values()->all()],
            'titre' => 'Rapport de stock',
            'periode' => 'Situation au '.now()->format('d/m/Y H:i'),
            'sections' => [[
                'titre' => 'État du stock',
                'colonnes' => [
                    ['Produit', 'texte'], ['Catégorie', 'texte'], ['Unité', 'texte'], ['Stock', 'nombre'], ['Seuil', 'nombre'], ['État', 'texte'],
                    ["Prix d'achat", 'fcfa'], ['Prix de vente', 'fcfa'], ['Valeur (achat)', 'fcfa'], ['Valeur (vente)', 'fcfa'],
                ],
                'lignes' => $lignes->map(fn ($l) => [
                    $l['nom'], $l['categorie'] ?? '—', $l['unite'], $l['stock'], $l['seuil_alerte'], $etats[$l['etat']] ?? $l['etat'],
                    $l['prix_achat'], $l['prix_vente'], $l['valeur_achat'], $l['valeur_vente'],
                ])->all(),
                'total' => ['Total', '', '', '', '', '', '', '', $resume['valeur_achat'], $resume['valeur_vente']],
            ]],
        ];
    }

    /** RAP-03 : dettes des clients et argent encaissé sur la période. */
    public function dettes(User $user, Carbon $du, Carbon $au): array
    {
        $clients = Dette::query()->where('dettes.statut', Dette::OUVERTE)
            ->join('clients', 'clients.id', '=', 'dettes.client_id')
            ->join('ventes', 'ventes.id', '=', 'dettes.vente_id')
            ->groupBy('clients.id', 'clients.nom', 'clients.telephone')
            ->orderByDesc(DB::raw('SUM(dettes.reste_a_payer)'))
            ->select('clients.id', 'clients.nom', 'clients.telephone', DB::raw('SUM(dettes.reste_a_payer) as du'),
                DB::raw('COUNT(*) as nb'), DB::raw('MIN(ventes.date) as plus_ancienne'))
            ->get()
            ->map(fn ($l) => [
                'client_id' => (int) $l->id, 'nom' => $l->nom, 'telephone' => $l->telephone, 'total_du' => (int) $l->du,
                'nombre_dettes' => (int) $l->nb, 'plus_ancienne' => Carbon::parse($l->plus_ancienne)->toDateString(),
                'anciennete_jours' => (int) Carbon::parse($l->plus_ancienne)->startOfDay()->diffInDays(today()),
            ]);

        $enc = $this->encaissements->periode($user, $du, $au, true);
        $totalDu = (int) $clients->sum('total_du');

        return [
            'donnees' => [
                'du' => $du->toDateString(), 'au' => $au->toDateString(),
                'total_du' => $totalDu, 'nombre_debiteurs' => $clients->count(),
                'clients' => $clients->values()->all(),
                'encaissements' => $enc,
            ],
            'titre' => 'Dettes et encaissements',
            'periode' => $this->libellePeriode($du, $au),
            'sections' => [
                [
                    'titre' => "Clients qui doivent de l'argent (situation actuelle)",
                    'colonnes' => [['Client', 'texte'], ['Téléphone', 'texte'], ['Dettes ouvertes', 'nombre'], ['Dette la plus ancienne', 'texte'], ['Âge (jours)', 'nombre'], ['Reste à payer', 'fcfa']],
                    'lignes' => $clients->map(fn ($c) => [$c['nom'], $c['telephone'] ?? '—', $c['nombre_dettes'], Carbon::parse($c['plus_ancienne'])->format('d/m/Y'), $c['anciennete_jours'], $c['total_du']])->all(),
                    'total' => ['Total à recevoir', '', '', '', '', $totalDu],
                ],
                [
                    'titre' => 'Encaissements de la période par mode de paiement',
                    'colonnes' => [['Mode', 'texte'], ['Montant', 'fcfa']],
                    'lignes' => $enc['par_mode']->map(fn ($m) => [$m['libelle'], $m['montant']])->all(),
                    'total' => ['Total encaissé (dont '.number_format($enc['dont_remboursements'], 0, ',', ' ').' FCFA de remboursements)', $enc['total']],
                ],
            ],
        ];
    }

    private function libellePeriode(Carbon $du, Carbon $au): string
    {
        return $du->isSameDay($au) ? 'Le '.$du->format('d/m/Y') : 'Du '.$du->format('d/m/Y').' au '.$au->format('d/m/Y');
    }
}
