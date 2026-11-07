<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsurePermission
{
    public function handle(Request $request, Closure $next, string ...$permissions): Response
    {
        $user = $request->user();

        foreach ($permissions as $permission) {
            if ($user?->aPermission($permission)) {
                return $next($request);
            }
        }

        return response()->json(['message' => __('Action non autorisée pour votre rôle.'), 'code' => 'permission_refusee'], 403);
    }
}
