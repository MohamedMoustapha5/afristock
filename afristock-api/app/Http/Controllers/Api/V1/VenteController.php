<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\VenteResource;
use App\Models\Paiement;
use App\Models\Vente;
use App\Services\FactureService;
use App\Services\VenteService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/** VEN-01 à VEN-06 : ventes, annulations, factures PDF, encaissements. */
class VenteController extends Controller
{
    public function store(Request $request, VenteService $ventes): JsonResponse
    {
        $entrepriseId = $request->user()->entreprise_id;

        $data = $request->validate([
            'uuid' => ['nullable', 'uuid'],
            'client_id' => ['nullable', Rule::exists('clients', 'id')->where('entreprise_id', $entrepriseId)],
            'remise' => ['nullable', 'integer', 'min:0', 'max:2000000000'],
            'date' => ['nullable', 'date', 'before_or_equal:'.now()->addMinutes(5)->toDateTimeString()],
            'lignes' => ['required', 'array', 'min:1', 'max:200'],
            'lignes.*.produit_id' => ['required', 'integer', Rule::exists('produits', 'id')->where('entreprise_id', $entrepriseId)->where('actif', true)],
            'lignes.*.quantite' => ['required', 'numeric', 'gt:0', 'max:99999999'],
            'lignes.*.remise' => ['nullable', 'integer', 'min:0', 'max:2000000000'],
            'paiements' => ['nullable', 'array', 'max:5'],
            'paiements.*.mode' => ['required', Rule::in(Paiement::MODES)],
            'paiements.*.montant' => ['required', 'integer', 'gt:0', 'max:2000000000'],
            'paiements.*.reference' => ['nullable', 'string', 'max:100'],
        ]);

        [$vente, $creee] = $ventes->enregistrer($request->user(), $data);

        return response()->json(['data' => new VenteResource($vente)], $creee ? 201 : 200);
    }

    public function index(Request $request)
    {
        $request->validate([
            'du' => ['nullable', 'date'],
            'au' => ['nullable', 'date'],
            'statut' => ['nullable', Rule::in([Vente::IMPAYEE, Vente::PARTIELLE, Vente::SOLDEE, Vente::ANNULEE])],
            'client_id' => ['nullable', 'integer'],
            'per_page' => ['nullable', 'integer', 'between:1,100'],
        ]);

        $query = $this->visibles($request)->with(['client:id,nom', 'vendeur:id,nom'])->orderByDesc('date')->orderByDesc('id');

        if ($request->filled('du')) {
            $query->where('date', '>=', Carbon::parse($request->query('du'))->startOfDay());
        }
        if ($request->filled('au')) {
            $query->where('date', '<=', Carbon::parse($request->query('au'))->endOfDay());
        }
        if ($request->filled('statut')) {
            $query->where('statut', $request->query('statut'));
        }
        if ($request->filled('client_id')) {
            $query->where('client_id', $request->query('client_id'));
        }
        if ($q = trim((string) $request->query('q'))) {
            $query->where('numero', 'like', '%'.addcslashes($q, '%_\\').'%');
        }

        return VenteResource::collection($query->paginate((int) $request->query('per_page', 30)));
    }

    public function show(Request $request, int $id): JsonResponse
    {
        $vente = $this->visibles($request)->with(['lignes', 'paiements', 'client:id,nom,telephone', 'vendeur:id,nom'])->findOrFail($id);

        return response()->json(['data' => new VenteResource($vente)]);
    }

    public function annuler(Request $request, int $id, VenteService $ventes): JsonResponse
    {
        $data = $request->validate(['motif' => ['required', 'string', 'min:3', 'max:255']]);
        $this->visibles($request)->findOrFail($id); // 404 si la vente n'est pas accessible à cet utilisateur

        return response()->json(['data' => new VenteResource($ventes->annuler($request->user(), $id, $data['motif']))]);
    }

    /** VEN-04 : facture / reçu PDF. */
    public function pdf(Request $request, int $id, FactureService $factures)
    {
        $vente = $this->visibles($request)->with(['lignes', 'paiements', 'client', 'vendeur'])->findOrFail($id);

        return response($factures->pdf($vente), 200, [
            'Content-Type' => 'application/pdf',
            'Content-Disposition' => 'inline; filename="'.$vente->numero.'.pdf"',
        ]);
    }

    /** VEN-06 : encaissements d'une période, par mode de paiement et par vendeur (par défaut : aujourd'hui). */
    public function encaissements(Request $request): JsonResponse
    {
        $request->validate(['du' => ['nullable', 'date'], 'au' => ['nullable', 'date']]);
        $du = Carbon::parse($request->query('du', today()))->startOfDay();
        $au = Carbon::parse($request->query('au', $du))->endOfDay();

        $base = fn () => Paiement::query()
            ->join('ventes', 'ventes.id', '=', 'paiements.vente_id')
            ->where('ventes.statut', '!=', Vente::ANNULEE)
            ->whereBetween('paiements.date', [$du, $au])
            ->when(! $request->user()->aPermission('ventes.voir_toutes'), fn ($q) => $q->where('ventes.user_id', $request->user()->id));

        $parMode = $base()->groupBy('paiements.mode')->select('paiements.mode', DB::raw('SUM(paiements.montant) as montant'))->get()
            ->map(fn ($r) => ['mode' => $r->mode, 'libelle' => Paiement::LIBELLES[$r->mode] ?? $r->mode, 'montant' => (int) $r->montant]);

        $parVendeur = $base()->leftJoin('users', 'users.id', '=', 'ventes.user_id')
            ->groupBy('ventes.user_id', 'users.nom')
            ->select('users.nom', DB::raw('SUM(paiements.montant) as montant'))->get()
            ->map(fn ($r) => ['vendeur' => $r->nom ?? 'Inconnu', 'montant' => (int) $r->montant]);

        return response()->json([
            'du' => $du->toDateString(),
            'au' => $au->toDateString(),
            'total' => (int) $parMode->sum('montant'),
            'par_mode' => $parMode->values(),
            'par_vendeur' => $parVendeur->values(),
        ]);
    }

    /** Un vendeur ne voit que ses ventes ; propriétaire et comptable voient toutes celles de l'entreprise. */
    private function visibles(Request $request)
    {
        $query = Vente::query();
        if (! $request->user()->aPermission('ventes.voir_toutes')) {
            $query->where('user_id', $request->user()->id);
        }

        return $query;
    }
}
