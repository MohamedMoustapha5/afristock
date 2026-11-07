<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\VenteResource;
use App\Models\Paiement;
use App\Models\Remboursement;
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

        $voirToutes = $request->user()->aPermission('ventes.voir_toutes');
        $moi = $request->user()->id;

        // Argent encaissé à la vente, puis argent reçu plus tard en remboursement de dettes (CLI-04) :
        // les deux entrent en caisse. Les ventes annulées sont exclues des deux.
        $ventes = fn () => Paiement::query()
            ->join('ventes', 'ventes.id', '=', 'paiements.vente_id')
            ->where('ventes.statut', '!=', Vente::ANNULEE)
            ->whereBetween('paiements.date', [$du, $au])
            ->when(! $voirToutes, fn ($q) => $q->where('ventes.user_id', $moi));

        $remboursements = fn () => Remboursement::query()
            ->join('dettes', 'dettes.id', '=', 'remboursements.dette_id')
            ->join('ventes', 'ventes.id', '=', 'dettes.vente_id')
            ->where('ventes.statut', '!=', Vente::ANNULEE)
            ->whereBetween('remboursements.date', [$du, $au])
            ->when(! $voirToutes, fn ($q) => $q->where('remboursements.user_id', $moi));

        $modesVentes = $ventes()->groupBy('paiements.mode')
            ->select('paiements.mode', DB::raw('SUM(paiements.montant) as montant'))->pluck('montant', 'mode');
        $modesRemb = $remboursements()->groupBy('remboursements.mode')
            ->select('remboursements.mode', DB::raw('SUM(remboursements.montant) as montant'))->pluck('montant', 'mode');

        $parMode = collect(Paiement::MODES)
            ->map(fn ($m) => [
                'mode' => $m,
                'libelle' => Paiement::LIBELLES[$m],
                'montant' => (int) (($modesVentes[$m] ?? 0) + ($modesRemb[$m] ?? 0)),
            ])
            ->filter(fn ($r) => $r['montant'] > 0)->values();

        $vendeursVentes = $ventes()->leftJoin('users', 'users.id', '=', 'ventes.user_id')
            ->groupBy('ventes.user_id', 'users.nom')
            ->select('ventes.user_id as uid', 'users.nom', DB::raw('SUM(paiements.montant) as montant'))->get();
        $vendeursRemb = $remboursements()->leftJoin('users', 'users.id', '=', 'remboursements.user_id')
            ->groupBy('remboursements.user_id', 'users.nom')
            ->select('remboursements.user_id as uid', 'users.nom', DB::raw('SUM(remboursements.montant) as montant'))->get();

        $parVendeur = $vendeursVentes->concat($vendeursRemb)->groupBy('uid')
            ->map(fn ($lignes) => ['vendeur' => $lignes->first()->nom ?? 'Inconnu', 'montant' => (int) $lignes->sum('montant')]);

        return response()->json([
            'du' => $du->toDateString(),
            'au' => $au->toDateString(),
            'total' => (int) $parMode->sum('montant'),
            'dont_remboursements' => (int) $modesRemb->sum(),
            'par_mode' => $parMode,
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
