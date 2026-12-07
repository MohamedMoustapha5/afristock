<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\PaiementAbonnement;
use App\Models\PlanAbonnement;
use App\Services\PaiementAbonnementService;
use App\Services\SasPayException;
use App\Services\SasPayService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class PaiementAbonnementController extends Controller
{
    public function creer(Request $request, SasPayService $saspay): JsonResponse
    {
        $user = $request->user();
        if (! $user->estActif() || ! $user->entreprise || $user->entreprise->estSuspendue()) {
            return response()->json(['message' => __('Le compte ne peut pas effectuer de paiement.'), 'code' => 'compte_inactif'], 403);
        }
        if (! $saspay->disponible()) {
            return response()->json(['message' => __('Le paiement SasPay n’est pas encore configuré.'), 'code' => 'paiement_indisponible'], 503);
        }

        $data = $request->validate(['plan' => ['required', 'string', 'exists:plans_abonnement,code']]);
        $plan = PlanAbonnement::query()->where('code', $data['plan'])->where('actif', true)->first();
        if (! $plan || $plan->code === 'essai' || $plan->prix_mensuel < 1) {
            return response()->json(['message' => __('Ce plan ne peut pas être acheté.'), 'code' => 'plan_non_payant'], 422);
        }
        if (! $user->email) {
            return response()->json(['message' => __('Ajoutez une adresse e-mail à votre compte pour payer avec SasPay.'), 'code' => 'email_requis'], 422);
        }

        $paiementExistant = PaiementAbonnement::query()
            ->where('entreprise_id', $user->entreprise_id)
            ->where('plan_id', $plan->id)
            ->where('montant', $plan->prix_mensuel)
            ->where('devise', $user->entreprise->devise)
            ->where('statut', 'en_attente')
            ->whereNotNull('checkout_url')
            ->where('created_at', '>', now()->subDay())
            ->latest('created_at')
            ->first();

        if ($paiementExistant) {
            return response()->json(['paiement' => [
                'id' => $paiementExistant->id,
                'checkout_url' => $paiementExistant->checkout_url,
                'statut' => $paiementExistant->statut,
            ]]);
        }

        $paiement = PaiementAbonnement::create([
            'id' => (string) Str::uuid(),
            'entreprise_id' => $user->entreprise_id,
            'plan_id' => $plan->id,
            'montant' => $plan->prix_mensuel,
            'devise' => $user->entreprise->devise,
            'statut' => 'initialisation',
        ]);

        try {
            $checkout = $saspay->creerCheckout($paiement, $user->email, $user->nom, $user->telephone);
        } catch (SasPayException $e) {
            $paiement->update(['statut' => 'echec']);

            return response()->json(['message' => __('Impossible de démarrer le paiement. Réessayez plus tard.'), 'code' => 'paiement_echec'], 502);
        }

        $paiement->update([
            'saspay_session_id' => $checkout['id'],
            'checkout_url' => $checkout['checkout_url'],
            'statut' => 'en_attente',
        ]);

        return response()->json(['paiement' => [
            'id' => $paiement->id,
            'checkout_url' => $paiement->checkout_url,
            'statut' => $paiement->statut,
        ]], 201);
    }

    public function statut(Request $request, string $id, PaiementAbonnementService $paiements): JsonResponse
    {
        $paiement = PaiementAbonnement::query()
            ->where('entreprise_id', $request->user()->entreprise_id)
            ->findOrFail($id);

        if ($paiement->statut === 'en_attente') {
            try {
                $paiement = $paiements->verifier($paiement);
            } catch (SasPayException $e) {
                return response()->json(['message' => __('Impossible de vérifier le paiement pour le moment.'), 'code' => 'verification_indisponible'], 502);
            }
        }

        return response()->json(['paiement' => [
            'id' => $paiement->id,
            'statut' => $paiement->fresh()->statut,
        ]]);
    }
}
