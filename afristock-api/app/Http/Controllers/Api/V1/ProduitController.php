<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProduitResource;
use App\Models\JournalActivite;
use App\Models\MouvementStock;
use App\Models\Produit;
use App\Services\StockService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** STK-01, STK-06, STK-07 : fiche produit, consultation du stock, alertes. */
class ProduitController extends Controller
{
    public function index(Request $request)
    {
        $request->validate([
            'etat' => ['nullable', Rule::in(['ok', 'bas', 'rupture', 'alerte'])],
            'per_page' => ['nullable', 'integer', 'between:1,200'],
        ]);

        $query = Produit::with('categorie')->orderBy('nom');

        $query->where('actif', ! $request->boolean('archives'));

        if ($q = trim((string) $request->query('q'))) {
            $motif = '%'.mb_strtolower(addcslashes($q, '%_\\')).'%';
            $query->where(fn ($w) => $w
                ->whereRaw('LOWER(nom) LIKE ?', [$motif])
                ->orWhereRaw('LOWER(reference) LIKE ?', [$motif]));
        }

        if ($request->filled('categorie_id')) {
            $query->where('categorie_id', $request->query('categorie_id'));
        }

        match ($request->query('etat')) {
            'rupture' => $query->where('stock_actuel', '<=', 0),
            'bas' => $query->where('stock_actuel', '>', 0)->where('seuil_alerte', '>', 0)
                ->whereColumn('stock_actuel', '<=', 'seuil_alerte'),
            'alerte' => $query->where(fn ($w) => $w->where('stock_actuel', '<=', 0)
                ->orWhere(fn ($b) => $b->where('seuil_alerte', '>', 0)->whereColumn('stock_actuel', '<=', 'seuil_alerte'))),
            'ok' => $query->where('stock_actuel', '>', 0)
                ->where(fn ($w) => $w->where('seuil_alerte', '<=', 0)->orWhereColumn('stock_actuel', '>', 'seuil_alerte')),
            default => null,
        };

        return ProduitResource::collection($query->paginate((int) $request->query('per_page', 50)));
    }

    public function show(int $id): JsonResponse
    {
        return response()->json(['data' => new ProduitResource(Produit::with('categorie')->findOrFail($id))]);
    }

    public function store(Request $request, StockService $stock): JsonResponse
    {
        $data = $this->valider($request);
        $data['stock_initial'] = $request->validate(['stock_initial' => ['nullable', 'numeric', 'min:0', 'max:99999999']])['stock_initial'] ?? 0;

        $entreprise = $request->user()->entreprise;
        $plan = $entreprise->abonnementCourant()?->plan;
        if ($plan?->max_produits !== null && Produit::actifs()->count() >= $plan->max_produits) {
            return response()->json([
                'message' => __('Votre plan :plan est limité à :max produits.', ['plan' => $plan->nom, 'max' => $plan->max_produits]),
                'code' => 'limite_plan',
            ], 422);
        }

        $data['seuil_alerte'] ??= $entreprise->parametre->seuil_alerte_defaut;
        $stockInitial = (float) $data['stock_initial'];
        unset($data['stock_initial']);

        $produit = Produit::create($data);

        if ($stockInitial > 0) {
            $stock->enregistrer($produit->id, MouvementStock::ENTREE, $stockInitial, $request->user(), 'Stock initial', $produit->prix_achat ?: null);
        }

        JournalActivite::enregistrer($request->user(), 'produit_cree', 'produit', ['produit_id' => $produit->id]);

        return response()->json(['data' => new ProduitResource($produit->refresh()->load('categorie'))], 201);
    }

    /** Le stock n'est pas modifiable ici : il ne bouge que par mouvements (voir StockController). */
    public function update(Request $request, int $id): JsonResponse
    {
        $produit = Produit::findOrFail($id);
        $produit->update($this->valider($request, $produit));

        JournalActivite::enregistrer($request->user(), 'produit_modifie', 'produit', ['produit_id' => $produit->id]);

        return response()->json(['data' => new ProduitResource($produit->load('categorie'))]);
    }

    /** Archiver : le produit disparaît des listes mais son historique (ventes, mouvements) est conservé. */
    public function archiver(Request $request, int $id): JsonResponse
    {
        $produit = Produit::findOrFail($id);
        $produit->update(['actif' => false]);
        JournalActivite::enregistrer($request->user(), 'produit_archive', 'produit', ['produit_id' => $produit->id]);

        return response()->json(['data' => new ProduitResource($produit->load('categorie'))]);
    }

    public function restaurer(Request $request, int $id): JsonResponse
    {
        $produit = Produit::findOrFail($id);

        $plan = $request->user()->entreprise->abonnementCourant()?->plan;
        if ($plan?->max_produits !== null && Produit::actifs()->count() >= $plan->max_produits) {
            return response()->json([
                'message' => __('Votre plan :plan est limité à :max produits.', ['plan' => $plan->nom, 'max' => $plan->max_produits]),
                'code' => 'limite_plan',
            ], 422);
        }

        $produit->update(['actif' => true]);

        return response()->json(['data' => new ProduitResource($produit->load('categorie'))]);
    }

    /** STK-07 : produits en rupture et sous le seuil minimum. */
    public function alertes(): JsonResponse
    {
        $ruptures = Produit::actifs()->where('stock_actuel', '<=', 0)->orderBy('nom');
        $bas = Produit::actifs()->where('stock_actuel', '>', 0)->where('seuil_alerte', '>', 0)
            ->whereColumn('stock_actuel', '<=', 'seuil_alerte')->orderBy('nom');

        return response()->json([
            'ruptures_count' => (clone $ruptures)->count(),
            'bas_count' => (clone $bas)->count(),
            'ruptures' => ProduitResource::collection($ruptures->limit(50)->get()),
            'bas' => ProduitResource::collection($bas->limit(50)->get()),
        ]);
    }

    private function valider(Request $request, ?Produit $produit = null): array
    {
        $entrepriseId = $request->user()->entreprise_id;
        $requis = $produit === null ? 'required' : 'sometimes'; // création : champs obligatoires

        $data = $request->validate([
            'nom' => [$requis, 'string', 'max:150'],
            'reference' => ['sometimes', 'nullable', 'string', 'max:60', Rule::unique('produits', 'reference')
                ->where('entreprise_id', $entrepriseId)->ignore($produit?->id)],
            'categorie_id' => ['sometimes', 'nullable', Rule::exists('categories', 'id')->where('entreprise_id', $entrepriseId)],
            'unite' => ['sometimes', 'string', 'max:30'],
            'prix_achat' => ['sometimes', 'integer', 'min:0', 'max:100000000'],
            'prix_vente' => [$requis, 'integer', 'min:0', 'max:100000000'],
            'seuil_alerte' => ['sometimes', 'nullable', 'numeric', 'min:0', 'max:99999999'],
        ] + ($produit === null ? [
            // identifiant généré par l'appareil (mode hors-ligne) ; non modifiable ensuite
            'uuid' => ['sometimes', 'nullable', 'uuid', 'unique:produits,uuid'],
        ] : []));

        if (isset($data['reference']) && trim($data['reference']) === '') {
            $data['reference'] = null;
        }
        // Un champ envoyé vide retombe sur la valeur par défaut au lieu d'écraser la colonne par NULL.
        foreach (['uuid', 'seuil_alerte'] as $champ) {
            if (array_key_exists($champ, $data) && $data[$champ] === null) {
                unset($data[$champ]);
            }
        }

        return $data;
    }
}
