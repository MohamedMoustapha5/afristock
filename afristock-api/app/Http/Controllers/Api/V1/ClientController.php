<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Client;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Clients : le strict nécessaire pour vendre à crédit (choisir ou créer un client).
 * L'historique, le solde détaillé et les remboursements arrivent au Sprint 4 (CLI-02 à CLI-04).
 */
class ClientController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Client::query()->orderBy('nom');

        if ($q = trim((string) $request->query('q'))) {
            $motif = '%'.mb_strtolower(addcslashes($q, '%_\\')).'%';
            $query->where(fn ($w) => $w->whereRaw('LOWER(nom) LIKE ?', [$motif])->orWhere('telephone', 'like', $motif));
        }

        return response()->json(['data' => $query->limit(100)->get()->map(fn ($c) => $this->format($c))]);
    }

    public function store(Request $request): JsonResponse
    {
        $request->merge(['telephone' => User::normaliserTelephone($request->input('telephone'))]);

        $data = $request->validate([
            'uuid' => ['nullable', 'uuid', 'unique:clients,uuid'],
            'nom' => ['required', 'string', 'max:150'],
            'telephone' => ['nullable', 'string', 'max:20'],
            'adresse' => ['nullable', 'string', 'max:255'],
        ]);

        if (empty($data['uuid'])) {
            unset($data['uuid']);
        }

        return response()->json(['data' => $this->format(Client::create($data)->refresh())], 201);
    }

    private function format(Client $c): array
    {
        return [
            'id' => $c->id,
            'uuid' => $c->uuid,
            'nom' => $c->nom,
            'telephone' => $c->telephone,
            'adresse' => $c->adresse,
            'solde_dette' => $c->solde_dette,
        ];
    }
}
