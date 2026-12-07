<?php

namespace App\Services;

use App\Models\PaiementAbonnement;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class SasPayService
{
    public function disponible(): bool
    {
        $environnement = config('services.saspay.environment');
        $cle = config('services.saspay.api_key');
        $prefixeAttendu = match ($environnement) {
            'sandbox' => 'sk_test_',
            'live' => 'sk_live_',
            default => null,
        };

        return is_string($cle) && $prefixeAttendu !== null && str_starts_with(trim($cle), $prefixeAttendu);
    }

    public function creerCheckout(PaiementAbonnement $paiement, string $email, string $nom, ?string $telephone): array
    {
        $corps = [
            'amount' => number_format($paiement->montant, 2, '.', ''),
            'currency' => $paiement->devise,
            'description' => 'Abonnement AfriStock - '.$paiement->plan->nom,
            'customer_email' => $email,
            'customer_name' => $nom,
            'metadata' => ['afristock_payment_id' => $paiement->id],
            'expires_at' => now()->addDay()->toIso8601String(),
        ];
        if (is_string($telephone) && trim($telephone) !== '') {
            $corps['customer_phone'] = $telephone;
        }

        $reponse = $this->requete('post', '/checkout-sessions/', $corps);

        $url = $reponse['checkout_url'] ?? null;
        $sessionId = $reponse['id'] ?? null;
        $hote = is_string($url) ? parse_url($url, PHP_URL_HOST) : null;
        $hotesAutorises = config('services.saspay.environment') === 'live'
            ? ['pay.saspay.me', 'checkout.saspay.me']
            : ['sandbox-checkout.saspay.me'];

        if (! is_string($sessionId) || ! is_string($url) || parse_url($url, PHP_URL_SCHEME) !== 'https'
            || ! in_array($hote, $hotesAutorises, true)) {
            Log::warning('Réponse de checkout SasPay invalide.', ['paiement_id' => $paiement->id]);
            throw new SasPayException('Réponse de checkout SasPay invalide.');
        }

        return ['id' => $sessionId, 'checkout_url' => $url];
    }

    public function statut(PaiementAbonnement $paiement): array
    {
        if (! $paiement->saspay_session_id) {
            throw new SasPayException('Session SasPay absente.');
        }

        $reponse = $this->requete('get', '/checkout-sessions/'.$paiement->saspay_session_id.'/status/');
        if (($reponse['id'] ?? null) !== $paiement->saspay_session_id) {
            Log::warning('Identifiant de session inattendu dans la réponse SasPay.', ['paiement_id' => $paiement->id]);
            throw new SasPayException('Réponse de statut SasPay invalide.');
        }

        return $reponse;
    }

    private function requete(string $methode, string $chemin, ?array $corps = null): array
    {
        if (! $this->disponible()) {
            throw new SasPayException('SasPay n’est pas configuré.');
        }

        $client = Http::acceptJson()
            ->withToken(config('services.saspay.api_key'))
            ->timeout(20);

        try {
            $reponse = $methode === 'post'
                ? $client->post(rtrim(config('services.saspay.base_url'), '/').$chemin, $corps ?? [])
                : $client->get(rtrim(config('services.saspay.base_url'), '/').$chemin);
        } catch (ConnectionException $e) {
            Log::warning('SasPay est injoignable.', ['endpoint' => $chemin]);
            throw new SasPayException('SasPay est injoignable.', previous: $e);
        }

        $json = $reponse->json();
        if (! $reponse->successful() || ! is_array($json) || ($json['success'] ?? true) === false) {
            $erreurs = is_array($json) ? data_get($json, 'errors', data_get($json, 'error', [])) : [];
            $erreurs = is_array($erreurs) ? $erreurs : [];
            $champsErreur = array_values(array_diff(array_keys($erreurs), ['code', 'message']));
            $detailsErreur = [];
            foreach ($erreurs as $champ => $messages) {
                if (! is_string($champ) || in_array($champ, ['code', 'message'], true)) {
                    continue;
                }

                $messages = is_array($messages) ? $messages : [$messages];
                $messages = array_values(array_filter(array_map(
                    fn ($message) => $this->messageErreurSecurise($message),
                    $messages,
                )));
                if ($messages !== []) {
                    $detailsErreur[$champ] = $messages;
                }
            }
            $messageErreur = is_array($json)
                ? (data_get($json, 'error.message') ?? data_get($json, 'message'))
                : null;
            $messageErreur = $this->messageErreurSecurise($messageErreur);

            Log::warning('Échec de requête SasPay.', [
                'http_status' => $reponse->status(),
                'code' => is_array($json) ? (data_get($json, 'error.code') ?? data_get($json, 'code')) : null,
                'error_fields' => $champsErreur,
                'error_details' => $detailsErreur,
                'error_message' => $messageErreur,
            ]);
            throw new SasPayException('La requête SasPay a échoué.');
        }

        $data = $json['data'] ?? $json;
        if (! is_array($data)) {
            Log::warning('Réponse SasPay mal formée.', ['http_status' => $reponse->status()]);
            throw new SasPayException('Réponse SasPay mal formée.');
        }

        return $data;
    }

    private function messageErreurSecurise(mixed $message): ?string
    {
        if (! is_string($message)) {
            return null;
        }

        $message = preg_replace('/sk_(?:test|live)_[A-Za-z0-9._~-]+/', '[redacted]', $message) ?? '';
        $message = preg_replace('/[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}/u', '[email]', $message) ?? '';
        $message = preg_replace('/(?<!\w)\+?\d[\d\s().-]{6,}\d(?!\w)/', '[phone]', $message) ?? '';

        return substr($message, 0, 200);
    }
}
