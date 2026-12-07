<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Un jeton de renouvellement ne peut servir qu'à consulter l'abonnement et payer. */
class EnsureTokenLimite
{
    public function handle(Request $request, Closure $next): Response
    {
        $token = $request->user()?->currentAccessToken();
        if (! $token || $token->can('*')) {
            return $next($request);
        }

        $paiement = $token->can('abonnement:payer')
            && ($request->isMethod('get') && (
                $request->is('api/v1/abonnement')
                || preg_match('#^api/v1/abonnement/paiements/[0-9a-f-]{36}$#i', $request->path())
            ) || $request->isMethod('post') && $request->is('api/v1/abonnement/paiements'));

        if ($paiement) {
            return $next($request);
        }

        return response()->json(['message' => __('Ce jeton est limité au renouvellement de l’abonnement.'), 'code' => 'jeton_limite'], 403);
    }
}
