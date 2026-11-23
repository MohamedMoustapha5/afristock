<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Services\AbonnementService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Écran « Abonnement » de l'application : état, plans proposés et façon de payer. */
class AbonnementController extends Controller
{
    public function show(Request $request, AbonnementService $abonnements): JsonResponse
    {
        return response()->json($abonnements->infos($request->user()->entreprise));
    }
}
