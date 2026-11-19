<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Client;
use App\Models\Dette;
use App\Models\Paiement;
use App\Services\RemboursementService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** CLI-03, CLI-04 : vue d'ensemble des dettes et enregistrement des remboursements. */
class DetteController extends Controller
{
    /** Dettes ouvertes de l'entreprise, les plus anciennes d'abord (`client_id` pour filtrer). */
    public function index(Request $request): JsonResponse
    {
        $request->validate(['client_id' => ['nullable', 'integer'], 'per_page' => ['nullable', 'integer', 'between:1,100']]);

        $query = Dette::where('statut', Dette::OUVERTE)->with(['client:id,nom,telephone', 'vente:id,numero,date'])->orderBy('id');
        if ($request->filled('client_id')) {
            $query->where('client_id', $request->query('client_id'));
        }

        $page = $query->paginate((int) $request->query('per_page', 50));

        return response()->json([
            'data' => $page->getCollection()->map(fn (Dette $d) => [
                'id' => $d->id,
                'client' => ['id' => $d->client->id, 'nom' => $d->client->nom, 'telephone' => $d->client->telephone],
                'vente_id' => $d->vente_id,
                'numero' => $d->vente->numero,
                'date' => $d->vente->date->toIso8601String(),
                'montant_initial' => $d->montant_initial,
                'reste_a_payer' => $d->reste_a_payer,
            ])->values(),
            'meta' => ['current_page' => $page->currentPage(), 'last_page' => $page->lastPage(), 'total' => $page->total()],
        ]);
    }

    /** Montant total à recevoir, nombre de débiteurs et de dettes ouvertes. */
    public function resume(): JsonResponse
    {
        $ouvertes = Dette::where('statut', Dette::OUVERTE);

        return response()->json([
            'total_du' => (int) (clone $ouvertes)->sum('reste_a_payer'),
            'nombre_debiteurs' => (clone $ouvertes)->distinct('client_id')->count('client_id'),
            'nombre_dettes' => (clone $ouvertes)->count(),
            'nombre_echues' => \App\Models\Dette::echues()->count(),
        ]);
    }

    /** Le client verse un montant : il est réparti sur ses dettes, de la plus ancienne à la plus récente. */
    public function rembourser(Request $request, int $clientId, RemboursementService $service): JsonResponse
    {
        Client::findOrFail($clientId); // 404 si le client n'appartient pas à l'entreprise

        $data = $request->validate([
            'montant' => ['required', 'integer', 'gt:0', 'max:2000000000'],
            'mode' => ['required', Rule::in(Paiement::MODES)],
            'reference' => ['nullable', 'string', 'max:100'],
            'uuid' => ['nullable', 'uuid'],
        ]);

        [$lignes, $creee] = $service->enregistrer(
            $request->user(), $clientId, $data['montant'], $data['mode'], $data['reference'] ?? null, $data['uuid'] ?? null,
        );

        $client = Client::findOrFail($clientId);
        $dettes = Dette::whereIn('id', $lignes->pluck('dette_id'))->with('vente:id,numero')->get()->keyBy('id');

        return response()->json(['data' => [
            'operation_uuid' => $lignes->first()->operation_uuid,
            'montant' => (int) $lignes->sum('montant'),
            'mode' => $data['mode'],
            'reference' => $lignes->first()->reference,
            'date' => $lignes->first()->date->toIso8601String(),
            'repartition' => $lignes->map(fn ($l) => [
                'dette_id' => $l->dette_id,
                'numero' => $dettes[$l->dette_id]->vente->numero,
                'montant' => $l->montant,
                'reste_a_payer' => $dettes[$l->dette_id]->reste_a_payer,
                'soldee' => $dettes[$l->dette_id]->statut === Dette::SOLDEE,
            ])->values(),
            'client' => ['id' => $client->id, 'nom' => $client->nom, 'solde_dette' => $client->solde_dette],
        ]], $creee ? 201 : 200);
    }
}
