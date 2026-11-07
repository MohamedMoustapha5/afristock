<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Bloque l'accès si le compte employé est désactivé, l'entreprise suspendue
 * ou l'abonnement expiré (diagramme de séquence « Authentification », cas 403).
 */
class EnsureCompteActif
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();
        $motif = $user ? self::motifRefus($user) : null;

        if ($motif !== null) {
            return response()->json(['message' => $motif, 'code' => 'compte_inactif'], 403);
        }

        return $next($request);
    }

    public static function motifRefus(\App\Models\User $user): ?string
    {
        if (! $user->estActif()) {
            return __("Votre compte a été désactivé. Contactez le propriétaire de l'entreprise.");
        }

        if ($user->is_platform_admin || ! $user->entreprise) {
            return __("Ce compte n'a pas accès à l'application mobile.");
        }

        if ($user->entreprise->estSuspendue()) {
            return __("Le compte de l'entreprise est suspendu. Contactez AfriStock.");
        }

        $abonnement = $user->entreprise->abonnementCourant();
        if (! $abonnement || ! $abonnement->donneAcces()) {
            return __("L'abonnement de l'entreprise a expiré. Veuillez le renouveler.");
        }

        return null;
    }
}
