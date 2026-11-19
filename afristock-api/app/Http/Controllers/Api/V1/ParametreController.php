<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\JournalActivite;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** PAR-01, PAR-02, PAR-03 : profil de l'entreprise, devise, taxes, mentions légales. */
class ParametreController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        return response()->json($this->payload($request));
    }

    public function update(Request $request): JsonResponse
    {
        $data = $request->validate([
            'nom' => ['sometimes', 'required', 'string', 'max:150'],
            'adresse' => ['sometimes', 'nullable', 'string', 'max:255'],
            'telephone' => ['sometimes', 'nullable', 'string', 'max:20'],
            'niu' => ['sometimes', 'nullable', 'string', 'max:50'],
            'devise' => ['sometimes', 'string', 'in:XAF'],
            'taux_tva' => ['sometimes', 'numeric', 'between:0,100'],
            'prefixe_facture' => ['sometimes', 'string', 'max:10', 'alpha_dash'],
            'modele_facture' => ['sometimes', 'string', 'max:50'],
            'mentions_legales' => ['sometimes', 'nullable', 'string', 'max:2000'],
            'seuil_alerte_defaut' => ['sometimes', 'numeric', 'min:0'],
            'delai_dette_jours' => ['sometimes', 'integer', 'between:1,365'],
        ]);

        $entreprise = $request->user()->entreprise;
        $entreprise->update(array_intersect_key($data, array_flip(['nom', 'adresse', 'telephone', 'niu', 'devise'])));
        $entreprise->parametre->update(array_diff_key($data, array_flip(['nom', 'adresse', 'telephone', 'niu', 'devise'])));

        JournalActivite::enregistrer($request->user(), 'parametres_modifies', 'entreprise', array_keys($data));

        return response()->json($this->payload($request));
    }

    private function payload(Request $request): array
    {
        $entreprise = $request->user()->entreprise->fresh(['parametre']);

        return [
            'entreprise' => $entreprise->only(['id', 'nom', 'adresse', 'telephone', 'niu', 'devise']) + ['logo_url' => ImageController::urlLogo($entreprise)],
            'parametres' => $entreprise->parametre->only([
                'taux_tva', 'prefixe_facture', 'modele_facture', 'mentions_legales', 'seuil_alerte_defaut', 'delai_dette_jours',
            ]),
        ];
    }
}
