<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\VenteResource;
use App\Models\Client;
use App\Models\Dette;
use App\Models\JournalActivite;
use App\Models\Parametre;
use App\Models\Remboursement;
use App\Models\User;
use App\Models\Vente;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** CLI-01 à CLI-03 : fiche client, historique des achats, solde et dettes. */
class ClientController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $request->validate(['per_page' => ['nullable', 'integer', 'between:1,100']]);

        $query = Client::query();

        if ($q = trim((string) $request->query('q'))) {
            $motif = '%'.mb_strtolower(addcslashes($q, '%_\\')).'%';
            $query->where(fn ($w) => $w->whereRaw('LOWER(nom) LIKE ?', [$motif])->orWhere('telephone', 'like', $motif));
        }

        // « Débiteurs » : ceux qui nous doivent de l'argent, les plus gros soldes d'abord.
        if ($request->boolean('debiteurs')) {
            $query->where('solde_dette', '>', 0)->orderByDesc('solde_dette')->orderBy('nom');
        } else {
            $query->orderBy('nom');
        }

        $page = $query->paginate((int) $request->query('per_page', 50));

        return response()->json([
            'data' => $this->avecSuivi($page->getCollection()),
            'meta' => ['current_page' => $page->currentPage(), 'last_page' => $page->lastPage(), 'total' => $page->total()],
        ]);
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

        $client = Client::create($data)->refresh();
        JournalActivite::enregistrer($request->user(), 'client_cree', 'client', ['client_id' => $client->id]);

        return response()->json(['data' => $this->format($client)], 201);
    }

    /** Fiche complète : statistiques d'achat, dettes ouvertes et derniers remboursements. */
    public function show(int $id): JsonResponse
    {
        $client = Client::findOrFail($id);

        $achats = Vente::where('client_id', $client->id)->where('statut', '!=', Vente::ANNULEE);

        return response()->json(['data' => $this->format($client) + [
            'nombre_ventes' => (clone $achats)->count(),
            'total_achats' => (int) (clone $achats)->sum('total'),
            'derniere_vente' => (clone $achats)->max('date'),
            'dettes' => $this->dettesOuvertes($client->id),
            'remboursements' => $this->historiqueRemboursements($client->id, 10),
        ]]);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $client = Client::findOrFail($id);
        $request->merge(['telephone' => User::normaliserTelephone($request->input('telephone'))]);

        $data = $request->validate([
            'nom' => ['sometimes', 'required', 'string', 'max:150'],
            'telephone' => ['sometimes', 'nullable', 'string', 'max:20'],
            'adresse' => ['sometimes', 'nullable', 'string', 'max:255'],
        ]);

        $client->update($data);
        JournalActivite::enregistrer($request->user(), 'client_modifie', 'client', ['client_id' => $client->id]);

        return response()->json(['data' => $this->format($client->refresh())]);
    }

    /** CLI-02 : tous les achats du client, quel que soit le vendeur (annulés compris, marqués comme tels). */
    public function ventes(Request $request, int $id)
    {
        $request->validate(['per_page' => ['nullable', 'integer', 'between:1,100']]);
        $client = Client::findOrFail($id);

        return VenteResource::collection(
            Vente::where('client_id', $client->id)->with(['client:id,nom', 'vendeur:id,nom'])
                ->orderByDesc('date')->orderByDesc('id')->paginate((int) $request->query('per_page', 30))
        );
    }

    public function remboursements(int $id): JsonResponse
    {
        $client = Client::findOrFail($id);

        return response()->json(['data' => $this->historiqueRemboursements($client->id, 100)]);
    }

    private function dettesOuvertes(int $clientId): array
    {
        return Dette::where('client_id', $clientId)->where('statut', Dette::OUVERTE)
            ->with('vente:id,numero,date')->orderBy('id')->get()
            ->map(fn (Dette $d) => [
                'id' => $d->id,
                'vente_id' => $d->vente_id,
                'numero' => $d->vente->numero,
                'date' => $d->vente->date->toIso8601String(),
                'montant_initial' => $d->montant_initial,
                'reste_a_payer' => $d->reste_a_payer,
            ])->all();
    }

    /** Un paiement qui solde plusieurs dettes est présenté comme UNE ligne (regroupé par opération). */
    private function historiqueRemboursements(int $clientId, int $limite): array
    {
        return Remboursement::where('client_id', $clientId)->with('utilisateur:id,nom')
            ->orderByDesc('date')->orderByDesc('id')->get()
            ->groupBy('operation_uuid')
            ->take($limite)
            ->map(fn ($lignes) => [
                'operation_uuid' => $lignes->first()->operation_uuid,
                'montant' => (int) $lignes->sum('montant'),
                'mode' => $lignes->first()->mode,
                'reference' => $lignes->first()->reference,
                'date' => $lignes->first()->date->toIso8601String(),
                'utilisateur' => $lignes->first()->utilisateur?->nom,
            ])->values()->all();
    }

    /** Ajoute à chaque client de la page son dernier achat et l'état de sa dette (une seule requête de chaque). */
    private function avecSuivi($clients)
    {
        $ids = $clients->pluck('id');
        $dernieres = Vente::whereIn('client_id', $ids)->where('statut', '!=', Vente::ANNULEE)
            ->groupBy('client_id')->selectRaw('client_id, MAX(date) as d')->pluck('d', 'client_id');
        $delai = Parametre::delaiDette();
        $echeances = Dette::whereIn('client_id', $ids)->where('statut', Dette::OUVERTE)->with('vente')->get()
            ->groupBy('client_id')->map(fn ($l) => $l->map(fn ($d) => $d->echeance($delai))->min());

        return $clients->map(function ($c) use ($dernieres, $echeances) {
            $e = $echeances[$c->id] ?? null;
            $statut = $c->solde_dette <= 0 ? 'a_jour' : ($e && $e->lt(today()) ? 'en_retard' : ($e && $e->lte(today()->addDays(7)) ? 'echeance_proche' : 'en_cours'));

            return $this->format($c) + ['derniere_vente' => $dernieres[$c->id] ?? null, 'statut_dette' => $statut];
        })->values();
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
