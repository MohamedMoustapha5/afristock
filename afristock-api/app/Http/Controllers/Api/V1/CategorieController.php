<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Categorie;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** STK-02 : catégories de produits. */
class CategorieController extends Controller
{
    public function index(): JsonResponse
    {
        $categories = Categorie::withCount('produits')->orderBy('nom')->get();

        return response()->json(['data' => $categories->map(fn ($c) => $this->format($c))]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'nom' => ['required', 'string', 'max:100', Rule::unique('categories', 'nom')->where('entreprise_id', $request->user()->entreprise_id)],
            'description' => ['nullable', 'string', 'max:255'],
        ]);

        return response()->json(['data' => $this->format(Categorie::create($data))], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $categorie = Categorie::findOrFail($id);

        $data = $request->validate([
            'nom' => ['required', 'string', 'max:100', Rule::unique('categories', 'nom')
                ->where('entreprise_id', $request->user()->entreprise_id)->ignore($categorie->id)],
            'description' => ['nullable', 'string', 'max:255'],
        ]);

        $categorie->update($data);

        return response()->json(['data' => $this->format($categorie)]);
    }

    /** Les produits de la catégorie supprimée restent, simplement sans catégorie. */
    public function destroy(int $id): JsonResponse
    {
        Categorie::findOrFail($id)->delete();

        return response()->json(['message' => __('Catégorie supprimée.')]);
    }

    private function format(Categorie $c): array
    {
        return [
            'id' => $c->id,
            'nom' => $c->nom,
            'description' => $c->description,
            'produits_count' => $c->produits_count ?? $c->produits()->count(),
        ];
    }
}
