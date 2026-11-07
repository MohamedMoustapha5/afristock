<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\MouvementResource;
use App\Models\MouvementStock;
use App\Models\Produit;
use App\Services\StockService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

/** STK-03, STK-05, STK-08 : entrées, ajustements / casse, historique. */
class StockController extends Controller
{
    public function __construct(private readonly StockService $stock) {}

    /** Approvisionnement : le prix d'achat saisi devient le prix d'achat de référence du produit. */
    public function entree(Request $request): JsonResponse
    {
        $data = $request->validate([
            'produit_id' => $this->produitActif(),
            'quantite' => ['required', 'numeric', 'gt:0', 'max:99999999'],
            'prix_achat' => ['nullable', 'integer', 'min:0', 'max:100000000'],
            'motif' => ['nullable', 'string', 'max:255'],
            'uuid' => ['nullable', 'uuid'],
        ]);

        return $this->repondre($this->stock->enregistrer(
            $data['produit_id'], MouvementStock::ENTREE, (float) $data['quantite'], $request->user(),
            $data['motif'] ?? null, $data['prix_achat'] ?? null, $data['uuid'] ?? null,
        ));
    }

    /**
     * Ajustement / inventaire / casse : le motif est obligatoire (STK-05).
     * - casse : `quantite` positive = quantité perdue ;
     * - ajustement : `quantite` signée (écart) OU `stock_constate` (stock réellement compté).
     */
    public function ajustement(Request $request): JsonResponse
    {
        $data = $request->validate([
            'produit_id' => $this->produitActif(),
            'type' => ['required', Rule::in([MouvementStock::AJUSTEMENT, MouvementStock::CASSE])],
            'quantite' => ['nullable', 'numeric', 'max:99999999', 'min:-99999999'],
            'stock_constate' => ['nullable', 'numeric', 'min:0', 'max:99999999'],
            'motif' => ['required', 'string', 'min:3', 'max:255'],
            'uuid' => ['nullable', 'uuid'],
        ]);

        $quantite = $data['quantite'] ?? null;
        $constate = $data['stock_constate'] ?? null;

        if ($data['type'] === MouvementStock::CASSE) {
            if ($quantite === null || (float) $quantite <= 0) {
                throw ValidationException::withMessages(['quantite' => __('Indiquez la quantité cassée ou perdue (supérieure à 0).')]);
            }
            $quantite = -(float) $quantite;
            $constate = null;
        } elseif (($quantite === null) === ($constate === null)) {
            throw ValidationException::withMessages(['quantite' => __("Indiquez soit l'écart, soit le stock constaté.")]);
        }

        return $this->repondre($this->stock->enregistrer(
            $data['produit_id'], $data['type'], $quantite === null ? null : (float) $quantite, $request->user(),
            $data['motif'], null, $data['uuid'] ?? null, $constate === null ? null : (float) $constate,
        ));
    }

    /** STK-08 : historique détaillé (date, utilisateur, quantité, motif). */
    public function mouvements(Request $request)
    {
        $request->validate([
            'produit_id' => ['nullable', 'integer'],
            'type' => ['nullable', Rule::in([
                MouvementStock::ENTREE, MouvementStock::SORTIE_VENTE, MouvementStock::AJUSTEMENT,
                MouvementStock::RETOUR, MouvementStock::CASSE,
            ])],
            'per_page' => ['nullable', 'integer', 'between:1,200'],
        ]);

        $query = MouvementStock::with(['produit:id,nom', 'user:id,nom'])->orderByDesc('date')->orderByDesc('id');

        if ($request->filled('produit_id')) {
            $query->where('produit_id', $request->query('produit_id'));
        }
        if ($request->filled('type')) {
            $query->where('type', $request->query('type'));
        }

        return MouvementResource::collection($query->paginate((int) $request->query('per_page', 50)));
    }

    /** Le produit doit exister dans l'entreprise et ne pas être archivé. */
    private function produitActif(): array
    {
        return ['required', 'integer', Rule::exists('produits', 'id')
            ->where('entreprise_id', request()->user()->entreprise_id)->where('actif', true)];
    }

    private function repondre(MouvementStock $mouvement): JsonResponse
    {
        $produit = Produit::with('categorie')->findOrFail($mouvement->produit_id);

        return response()->json([
            'data' => new MouvementResource($mouvement->load(['produit:id,nom', 'user:id,nom'])),
            'produit' => new \App\Http\Resources\ProduitResource($produit),
        ], $mouvement->wasRecentlyCreated ? 201 : 200);
    }
}
