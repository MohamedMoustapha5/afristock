<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Langue des messages, des factures et des rapports : celle de l'en-tête `Accept-Language`
 * envoyé par l'application (français ou anglais, français par défaut).
 */
class SetLocale
{
    public const LANGUES = ['fr', 'en'];

    public function handle(Request $request, Closure $next): Response
    {
        $langue = $request->getPreferredLanguage(self::LANGUES) ?? 'fr';
        app()->setLocale(in_array($langue, self::LANGUES, true) ? $langue : 'fr');

        $reponse = $next($request);
        $reponse->headers->set('Content-Language', app()->getLocale());

        return $reponse;
    }
}
