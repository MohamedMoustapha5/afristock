<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Middleware\EnsureCompteActif;
use App\Services\AbonnementService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Écran « Abonnement » de l'application : état, plans proposés et façon de payer. */
class AbonnementController extends Controller
{
    public function show(Request $request, AbonnementService $abonnements): JsonResponse
    {
        $jeton = $request->user()->currentAccessToken();
        if ((! $jeton?->can('abonnement:payer') || $jeton->can('*'))
            && ($refus = EnsureCompteActif::reponseRefus($request->user()))) {
            return $refus;
        }

        $infos = $abonnements->infos($request->user()->entreprise);
        $infos['paiement']['saspay_autorise'] = $request->user()->aPermission('parametres.gerer');

        return response()->json($infos);
    }
}
