<?php

namespace App\Services;

use App\Models\Dette;
use App\Models\Paiement;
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

    /**
     * RAP-01 : ventes de la période (annulées exclues des totaux, listées dans le détail).
     * Le détail ligne par ligne (jusqu'à des dizaines de milliers de ventes) n'est construit que pour les exports.
     */
    public function ventes(Carbon $du, Carbon $au, bool $detail = false): array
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
            ->joinSub($valides()->select('ventes.id', 'ventes.sous_total', 'ventes.remise'), 'v', 'v.id', '=', 'lignes_vente.vente_id')
            // La remise globale d'une vente est répartie au prorata de ses lignes : la somme par produit égale le chiffre d'affaires.
            ->groupBy('lignes_vente.designation', 'lignes_vente.unite')->orderByDesc(DB::raw('SUM(lignes_vente.total * 1.0 * (v.sous_total - v.remise) / CASE WHEN v.sous_total = 0 THEN 1 ELSE v.sous_total END)'))->limit(50)
            ->select('lignes_vente.designation', 'lignes_vente.unite', DB::raw('SUM(lignes_vente.quantite) as quantite'), DB::raw('ROUND(SUM(lignes_vente.total * 1.0 * (v.sous_total - v.remise) / CASE WHEN v.sous_total = 0 THEN 1 ELSE v.sous_total END)) as ca'))->get()
            ->map(fn ($l) => ['designation' => $l->designation, 'unite' => $l->unite, 'quantite' => (float) $l->quantite, 'chiffre_affaires' => (int) $l->ca])->all();

        $annulees = Vente::query()->where('statut', Vente::ANNULEE)->whereBetween('date', [$du, $au])->count();

        $sections = $detail ? [$this->detailVentes($du, $au)] : [];

        return [
            'donnees' => [
                'du' => $du->toDateString(), 'au' => $au->toDateString(),
                'nombre_ventes' => $nb, 'chiffre_affaires' => $ca, 'tva' => (int) $t->tva, 'remises' => (int) $t->remises,
                'encaisse_sur_ventes' => (int) $t->paye, 'panier_moyen' => $nb > 0 ? intdiv($ca, $nb) : 0, 'ventes_annulees' => $annulees,
                'par_jour' => $parJour, 'par_vendeur' => $parVendeur, 'par_produit' => $parProduit,
            ],
            'titre' => __('Rapport des ventes'),
            'periode' => $this->libellePeriode($du, $au),
            'sections' => [
                ...$sections,
                [
                    'titre' => __('Par produit'),
                    'colonnes' => [[__('Produit'), 'texte'], [__('Unité'), 'texte'], [__('Quantité'), 'nombre'], [__("Chiffre d'affaires"), 'fcfa']],
                    'lignes' => array_map(fn ($p) => [$p['designation'], $p['unite'], $p['quantite'], $p['chiffre_affaires']], $parProduit),
                ],
                [
                    'titre' => __('Par vendeur'),
                    'colonnes' => [[__('Vendeur'), 'texte'], [__('Ventes'), 'nombre'], [__("Chiffre d'affaires"), 'fcfa']],
                    'lignes' => array_map(fn ($p) => [$p['vendeur'], $p['nombre_ventes'], $p['chiffre_affaires']], $parVendeur),
                ],
            ],
        ];
    }

    /** Une ligne par vente, lue au fil de l'eau (curseur) : la mémoire ne dépend pas du nombre de ventes. */
    private function detailVentes(Carbon $du, Carbon $au): array
    {
        $libelles = [Vente::SOLDEE => __('Soldée'), Vente::PARTIELLE => __('Partielle'), Vente::IMPAYEE => __('Impayée'), Vente::ANNULEE => __('Annulée')];
        $passage = __('Client de passage');
        $total = $tva = $paye = $reste = 0;
        $lignes = [];

        $requete = DB::table('ventes')
            ->leftJoin('clients', 'clients.id', '=', 'ventes.client_id')
            ->leftJoin('users', 'users.id', '=', 'ventes.user_id')
            ->whereBetween('ventes.date', [$du, $au])
            ->where('ventes.entreprise_id', auth()->user()->entreprise_id)
            ->orderBy('ventes.date')->orderBy('ventes.id')
            ->select('ventes.numero', 'ventes.date', 'ventes.total', 'ventes.tva', 'ventes.montant_paye', 'ventes.statut', 'clients.nom as client', 'users.nom as vendeur');

        foreach ($requete->cursor() as $v) {
            $annulee = $v->statut === Vente::ANNULEE;
            $r = $annulee ? 0 : max($v->total - $v->montant_paye, 0);
            $lignes[] = [$v->numero, Carbon::parse($v->date)->format('d/m/Y H:i'), $v->client ?? $passage, $v->vendeur ?? '—', $v->total, $v->tva, $v->montant_paye, $r, $libelles[$v->statut] ?? $v->statut];
            if (! $annulee) {
                $total += $v->total;
                $tva += $v->tva;
                $paye += $v->montant_paye;
                $reste += $r;
            }
        }

        return [
            'titre' => __('Détail des ventes'),
            'colonnes' => [
                [__('Facture'), 'texte'], [__('Date'), 'texte'], [__('Client'), 'texte'], [__('Vendeur'), 'texte'],
                [__('Total TTC'), 'fcfa'], [__('TVA incluse'), 'fcfa'], [__('Payé'), 'fcfa'], [__('Reste à payer'), 'fcfa'], [__('Statut'), 'texte'],
            ],
            'lignes' => $lignes,
            'total' => [__('Total (hors ventes annulées)'), '', '', '', $total, $tva, $paye, $reste, ''],
        ];
    }

    /**
     * RAP-05 : marge par produit = chiffre d'affaires − coût d'achat (prix d'achat figé au moment de la vente).
     * La remise globale d'une vente est répartie au prorata de ses lignes, comme dans le rapport des ventes.
     */
    public function marges(Carbon $du, Carbon $au, bool $detail = false): array
    {
        $net = 'lignes_vente.total * 1.0 * (v.sous_total - v.remise) / CASE WHEN v.sous_total = 0 THEN 1 ELSE v.sous_total END';

        $requete = DB::table('lignes_vente')
            ->joinSub(
                Vente::query()->where('ventes.statut', '!=', Vente::ANNULEE)->whereBetween('ventes.date', [$du, $au])->select('ventes.id', 'ventes.sous_total', 'ventes.remise'),
                'v', 'v.id', '=', 'lignes_vente.vente_id',
            )
            ->groupBy('lignes_vente.designation', 'lignes_vente.unite')
            ->select(
                'lignes_vente.designation', 'lignes_vente.unite',
                DB::raw('SUM(lignes_vente.quantite) as quantite'),
                DB::raw("ROUND(SUM($net)) as ca"),
                DB::raw('ROUND(SUM(lignes_vente.quantite * COALESCE(lignes_vente.prix_achat, 0))) as cout'),
            );

        $lignes = $requete->get()->map(function ($l) {
            $ca = (int) $l->ca;
            $cout = (int) $l->cout;
            $marge = $ca - $cout;

            return [
                'designation' => $l->designation, 'unite' => $l->unite, 'quantite' => (float) $l->quantite,
                'chiffre_affaires' => $ca, 'cout' => $cout, 'marge' => $marge,
                'taux_marge' => $ca > 0 ? round($marge / $ca * 100, 1) : null,
            ];
        })->sortByDesc('marge')->values();

        $ca = (int) $lignes->sum('chiffre_affaires');
        $cout = (int) $lignes->sum('cout');
        $marge = $ca - $cout;

        return [
            'donnees' => [
                'du' => $du->toDateString(), 'au' => $au->toDateString(),
                'chiffre_affaires' => $ca, 'cout' => $cout, 'marge' => $marge,
                'taux_marge' => $ca > 0 ? round($marge / $ca * 100, 1) : null,
                'par_produit' => $lignes->take(50)->all(),
            ],
            'titre' => __('Marges par produit'),
            'periode' => $this->libellePeriode($du, $au),
            'sections' => $detail ? [[
                'titre' => __('Marges par produit'),
                'colonnes' => [
                    [__('Produit'), 'texte'], [__('Unité'), 'texte'], [__('Quantité'), 'nombre'],
                    [__("Chiffre d'affaires"), 'fcfa'], [__("Coût d'achat"), 'fcfa'], [__('Marge'), 'fcfa'], [__('Taux de marge (%)'), 'nombre'],
                ],
                'lignes' => $lignes->map(fn ($l) => [$l['designation'], $l['unite'], $l['quantite'], $l['chiffre_affaires'], $l['cout'], $l['marge'], $l['taux_marge'] ?? ''])->all(),
                'total' => [__('Total'), '', '', $ca, $cout, $marge, $ca > 0 ? round($marge / $ca * 100, 1) : ''],
            ]] : [],
        ];
    }

    /**
     * RAP-06 : clôture de caisse. Ce qui est entré en caisse sur la période (ventes et remboursements), par mode et par
     * vendeur, avec les ventes à crédit et annulées. `$toutes = false` : seulement les opérations de l'utilisateur.
     */
    public function cloture(User $user, Carbon $du, Carbon $au, bool $toutes): array
    {
        $enc = $this->encaissements->periode($user, $du, $au, $toutes);

        $ventes = fn () => Vente::query()->whereBetween('ventes.date', [$du, $au])->when(! $toutes, fn ($q) => $q->where('ventes.user_id', $user->id));
        $valides = $ventes()->where('ventes.statut', '!=', Vente::ANNULEE)
            ->selectRaw('COUNT(*) as nb, COALESCE(SUM(ventes.total),0) as ca, COALESCE(SUM(ventes.total - ventes.montant_paye),0) as credit')->first();
        $annulees = $ventes()->where('ventes.statut', Vente::ANNULEE)->selectRaw('COUNT(*) as nb, COALESCE(SUM(ventes.total),0) as montant')->first();

        $especes = (int) ($enc['par_mode']->firstWhere('mode', 'especes')['montant'] ?? 0);
        $modes = ['especes', 'mtn_momo', 'orange_money'];

        return [
            'donnees' => [
                'du' => $du->toDateString(), 'au' => $au->toDateString(),
                'portee' => $toutes ? 'entreprise' : 'moi',
                'total_encaisse' => $enc['total'], 'dont_remboursements' => $enc['dont_remboursements'], 'especes' => $especes,
                'par_mode' => $enc['par_mode'], 'par_vendeur_mode' => $enc['par_vendeur_mode'],
                'nombre_ventes' => (int) $valides->nb, 'chiffre_affaires' => (int) $valides->ca, 'a_credit' => (int) $valides->credit,
                'ventes_annulees' => ['nombre' => (int) $annulees->nb, 'montant' => (int) $annulees->montant],
            ],
            'titre' => __('Clôture de caisse'),
            'periode' => $this->libellePeriode($du, $au),
            'sections' => [
                [
                    'titre' => __('Encaissements par mode de paiement'),
                    'colonnes' => [[__('Mode'), 'texte'], [__('Montant'), 'fcfa']],
                    'lignes' => $enc['par_mode']->map(fn ($m) => [$m['libelle'], $m['montant']])->all(),
                    'total' => [__('Total encaissé'), $enc['total']],
                ],
                [
                    'titre' => __('Par vendeur'),
                    'colonnes' => [[__('Vendeur'), 'texte'], [Paiement::libelle('especes'), 'fcfa'], [Paiement::libelle('mtn_momo'), 'fcfa'], [Paiement::libelle('orange_money'), 'fcfa'], [__('Total'), 'fcfa']],
                    'lignes' => collect($enc['par_vendeur_mode'])->map(fn ($v) => [$v['vendeur'], ...array_map(fn ($m) => $v['modes'][$m] ?? 0, $modes), $v['total']])->all(),
                    'total' => [__('Total'), ...array_map(fn ($m) => collect($enc['par_vendeur_mode'])->sum(fn ($v) => $v['modes'][$m] ?? 0), $modes), $enc['total']],
                ],
                [
                    'titre' => __('Ventes de la période'),
                    'colonnes' => [[__('Indicateur'), 'texte'], [__('Valeur'), 'fcfa']],
                    'lignes' => [
                        [__("Chiffre d'affaires"), (int) $valides->ca],
                        [__('Ventes à crédit (reste à payer)'), (int) $valides->credit],
                        [__('Ventes annulées'), (int) $annulees->montant],
                    ],
                ],
            ],
        ];
    }

    /**
     * RAP-02 : état du stock et valeur du stock. Les totaux sont calculés par la base ; l'écran ne reçoit que les
     * produits à surveiller (rupture, stock bas), la liste complète n'étant construite que pour les exports.
     */
    public function stock(bool $detail = false): array
    {
        $etat = "CASE WHEN stock_actuel <= 0 THEN 'rupture' WHEN seuil_alerte > 0 AND stock_actuel <= seuil_alerte THEN 'bas' ELSE 'ok' END";

        $t = Produit::actifs()->selectRaw(
            "COUNT(*) as n, "
            ."COALESCE(SUM(CASE WHEN stock_actuel <= 0 THEN 1 ELSE 0 END),0) as ruptures, "
            ."COALESCE(SUM(CASE WHEN stock_actuel > 0 AND seuil_alerte > 0 AND stock_actuel <= seuil_alerte THEN 1 ELSE 0 END),0) as bas, "
            ."COALESCE(SUM(CASE WHEN stock_actuel > 0 THEN ROUND(stock_actuel * prix_achat) ELSE 0 END),0) as va, "
            ."COALESCE(SUM(CASE WHEN stock_actuel > 0 THEN ROUND(stock_actuel * prix_vente) ELSE 0 END),0) as vv"
        )->first();

        $resume = [
            'produits' => (int) $t->n, 'ruptures' => (int) $t->ruptures, 'bas' => (int) $t->bas,
            'valeur_achat' => (int) $t->va, 'valeur_vente' => (int) $t->vv,
        ];
        $resume['marge_potentielle'] = $resume['valeur_vente'] - $resume['valeur_achat'];

        $ligne = fn ($p) => [
            'id' => (int) $p->id, 'nom' => $p->nom, 'categorie' => $p->categorie, 'unite' => $p->unite,
            'stock' => (float) $p->stock_actuel, 'seuil_alerte' => (float) $p->seuil_alerte, 'etat' => $p->etat,
            'prix_achat' => (int) $p->prix_achat, 'prix_vente' => (int) $p->prix_vente,
            'valeur_achat' => (int) round(max(0, (float) $p->stock_actuel) * $p->prix_achat),
            'valeur_vente' => (int) round(max(0, (float) $p->stock_actuel) * $p->prix_vente),
        ];
        $requete = fn () => DB::table('produits')
            ->leftJoin('categories', 'categories.id', '=', 'produits.categorie_id')
            ->where('produits.entreprise_id', auth()->user()->entreprise_id)->where('produits.actif', true)
            ->select('produits.id', 'produits.nom', 'produits.unite', 'produits.stock_actuel', 'produits.seuil_alerte', 'produits.prix_achat', 'produits.prix_vente',
                'categories.nom as categorie', DB::raw(str_replace(['stock_actuel', 'seuil_alerte'], ['produits.stock_actuel', 'produits.seuil_alerte'], $etat).' as etat'));

        $aSurveiller = $requete()->whereRaw('produits.stock_actuel <= 0 OR (produits.seuil_alerte > 0 AND produits.stock_actuel <= produits.seuil_alerte)')
            ->orderBy('produits.stock_actuel')->orderBy('produits.nom')->limit(200)->get()->map($ligne)->all();

        $sections = [];
        if ($detail) {
            $etats = ['ok' => __('Normal'), 'bas' => __('Stock bas'), 'rupture' => __('Rupture')];
            $lignes = [];
            foreach ($requete()->orderBy('produits.nom')->cursor() as $p) {
                $l = $ligne($p);
                $lignes[] = [
                    $l['nom'], $l['categorie'] ?? '—', $l['unite'], $l['stock'], $l['seuil_alerte'], $etats[$l['etat']] ?? $l['etat'],
                    $l['prix_achat'], $l['prix_vente'], $l['valeur_achat'], $l['valeur_vente'],
                ];
            }
            $sections[] = [
                'titre' => __('État du stock'),
                'colonnes' => [
                    [__('Produit'), 'texte'], [__('Catégorie'), 'texte'], [__('Unité'), 'texte'], [__('Stock'), 'nombre'], [__('Seuil'), 'nombre'], [__('État'), 'texte'],
                    [__("Prix d'achat"), 'fcfa'], [__('Prix de vente'), 'fcfa'], [__('Valeur (achat)'), 'fcfa'], [__('Valeur (vente)'), 'fcfa'],
                ],
                'lignes' => $lignes,
                'total' => [__('Total'), '', '', '', '', '', '', '', $resume['valeur_achat'], $resume['valeur_vente']],
            ];
        }

        return [
            'donnees' => $resume + ['produits_detail' => $aSurveiller],
            'titre' => __('Rapport de stock'),
            'periode' => __('Situation au :date', ['date' => now()->format('d/m/Y H:i')]),
            'sections' => $sections,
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
            'titre' => __('Dettes et encaissements'),
            'periode' => $this->libellePeriode($du, $au),
            'sections' => [
                [
                    'titre' => __("Clients qui doivent de l'argent (situation actuelle)"),
                    'colonnes' => [[__('Client'), 'texte'], [__('Téléphone'), 'texte'], [__('Dettes ouvertes'), 'nombre'], [__('Dette la plus ancienne'), 'texte'], [__('Âge (jours)'), 'nombre'], [__('Reste à payer'), 'fcfa']],
                    'lignes' => $clients->map(fn ($c) => [$c['nom'], $c['telephone'] ?? '—', $c['nombre_dettes'], Carbon::parse($c['plus_ancienne'])->format('d/m/Y'), $c['anciennete_jours'], $c['total_du']])->all(),
                    'total' => [__('Total à recevoir'), '', '', '', '', $totalDu],
                ],
                [
                    'titre' => __('Encaissements de la période par mode de paiement'),
                    'colonnes' => [[__('Mode'), 'texte'], [__('Montant'), 'fcfa']],
                    'lignes' => $enc['par_mode']->map(fn ($m) => [$m['libelle'], $m['montant']])->all(),
                    'total' => [__('Total encaissé (dont :montant FCFA de remboursements)', ['montant' => number_format($enc['dont_remboursements'], 0, ',', ' ')]), $enc['total']],
                ],
            ],
        ];
    }

    private function libellePeriode(Carbon $du, Carbon $au): string
    {
        return $du->isSameDay($au) ? __('Le :date', ['date' => $du->format('d/m/Y')]) : __('Du :du au :au', ['du' => $du->format('d/m/Y'), 'au' => $au->format('d/m/Y')]);
    }
}
