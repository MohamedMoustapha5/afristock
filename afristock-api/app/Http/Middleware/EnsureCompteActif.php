<?php

namespace App\Http\Middleware;

use App\Models\User;
use App\Services\AbonnementService;
use Closure;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Bloque l'accès si le compte employé est désactivé, l'entreprise suspendue
 * ou l'abonnement expiré (diagramme de séquence « Authentification », cas 403).
 */
class EnsureCompteActif
{
    public const ABONNEMENT_EXPIRE = 'abonnement_expire';

    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();
        $refus = $user ? self::reponseRefus($user) : null;

        return $refus ?? $next($request);
    }

    /**
     * Réponse 403 à renvoyer quand l'utilisateur n'a plus accès, sinon null.
     * Abonnement expiré : la réponse contient aussi de quoi payer (plans, numéros, référence),
     * pour que l'application affiche l'écran de renouvellement sans avoir accès au reste de l'API.
     */
    public static function reponseRefus(User $user): ?JsonResponse
    {
        $motif = self::motifRefus($user);
        if ($motif === null) {
            return null;
        }

        $corps = ['message' => $motif, 'code' => 'compte_inactif'];
        if (self::abonnementExpire($user)) {
            $infos = app(AbonnementService::class)->infos($user->entreprise);
            $infos['paiement']['saspay_autorise'] = $user->aPermission('parametres.gerer');
            $corps += ['motif' => self::ABONNEMENT_EXPIRE, 'abonnement' => $infos];
        }

        return response()->json($corps, 403);
    }

    public static function motifRefus(User $user): ?string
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

        if (self::abonnementExpire($user)) {
            return __("L'abonnement de l'entreprise a expiré. Veuillez le renouveler.");
        }

        return null;
    }

    /** Seul motif de refus que l'entreprise peut lever elle-même, en payant. */
    private static function abonnementExpire(User $user): bool
    {
        if (! $user->estActif() || $user->is_platform_admin || ! $user->entreprise || $user->entreprise->estSuspendue()) {
            return false;
        }
        $abonnement = $user->entreprise->abonnementCourant();

        return ! $abonnement || ! $abonnement->donneAcces();
    }
}
