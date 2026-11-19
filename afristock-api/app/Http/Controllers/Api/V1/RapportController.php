<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Services\ExportService;
use App\Services\RapportService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Carbon;
use Illuminate\Validation\ValidationException;

/** RAP-01 à RAP-04 : rapports de ventes, de stock, de dettes et encaissements, avec export PDF / Excel. */
class RapportController extends Controller
{
    public function __construct(private readonly RapportService $rapports, private readonly ExportService $export) {}

    public function ventes(Request $request): JsonResponse|Response
    {
        [$du, $au] = $this->periode($request);

        return $this->repondre($request, $this->rapports->ventes($du, $au, $request->query('format', 'json') !== 'json'), 'rapport-ventes');
    }

    public function marges(Request $request): JsonResponse|Response
    {
        [$du, $au] = $this->periode($request);

        return $this->repondre($request, $this->rapports->marges($du, $au, $request->query('format', 'json') !== 'json'), 'rapport-marges');
    }

    /** Clôture de caisse : par défaut la journée d'aujourd'hui ; le vendeur ne voit que ses propres encaissements. */
    public function cloture(Request $request): JsonResponse|Response
    {
        [$du, $au] = $this->periode($request, today());
        $toutes = $request->user()->aPermission('ventes.voir_toutes');

        return $this->repondre($request, $this->rapports->cloture($request->user(), $du, $au, $toutes), 'cloture-caisse');
    }

    public function stock(Request $request): JsonResponse|Response
    {
        return $this->repondre($request, $this->rapports->stock($request->query('format', 'json') !== 'json'), 'rapport-stock');
    }

    public function dettes(Request $request): JsonResponse|Response
    {
        [$du, $au] = $this->periode($request);

        return $this->repondre($request, $this->rapports->dettes($request->user(), $du, $au), 'rapport-dettes');
    }

    /** Période demandée (par défaut : du 1er du mois à aujourd'hui), 366 jours au plus. */
    private function periode(Request $request, ?Carbon $debutParDefaut = null): array
    {
        $request->validate(['du' => ['nullable', 'date'], 'au' => ['nullable', 'date']]);
        $du = Carbon::parse($request->query('du', $debutParDefaut ?? today()->startOfMonth()))->startOfDay();
        $au = Carbon::parse($request->query('au', today()))->endOfDay();

        if ($au->lt($du)) {
            throw ValidationException::withMessages(['au' => __('La date de fin doit être après la date de début.')]);
        }
        if ($du->diffInDays($au) > 366) {
            throw ValidationException::withMessages(['au' => __('La période ne peut pas dépasser un an.')]);
        }

        return [$du, $au];
    }

    private function repondre(Request $request, array $rapport, string $nom): JsonResponse|Response
    {
        $request->validate(['format' => ['nullable', 'in:json,pdf,xlsx']]);
        $format = $request->query('format', 'json');

        if ($format === 'json') {
            return response()->json(['data' => $rapport['donnees']]);
        }

        // L'export est une permission distincte de la consultation.
        abort_unless($request->user()->aPermission('rapports.exporter'), 403, __("Vous n'avez pas le droit d'exporter les rapports."));

        $entreprise = $request->user()->entreprise->nom;
        $fichier = $nom.'-'.now()->format('Ymd');

        if ($format === 'pdf') {
            return response($this->export->pdf($rapport, $entreprise), 200, [
                'Content-Type' => 'application/pdf',
                'Content-Disposition' => 'attachment; filename="'.$fichier.'.pdf"',
            ]);
        }

        return response($this->export->xlsx($rapport, $entreprise), 200, [
            'Content-Type' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            'Content-Disposition' => 'attachment; filename="'.$fichier.'.xlsx"',
        ]);
    }
}
