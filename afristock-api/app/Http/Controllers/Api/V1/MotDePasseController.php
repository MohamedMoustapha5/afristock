<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Mail\CodeReinitialisation;
use App\Models\JournalActivite;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;

/**
 * UTI-02 : mot de passe oublié. Un code à six chiffres, valable 15 minutes, est envoyé par e-mail.
 * Une réponse identique est donnée que le compte existe ou non (aucune fuite sur les comptes existants).
 */
class MotDePasseController extends Controller
{
    private const VALIDITE_MINUTES = 15;

    private const ESSAIS_MAX = 5;

    public function demander(Request $request): JsonResponse
    {
        $data = $request->validate(['identifiant' => ['required', 'string', 'max:190']]);
        $user = $this->trouver($data['identifiant']);

        // Seuls les comptes avec e-mail et actifs reçoivent un code (pas de SMS en V1).
        if ($user && $user->email && ($user->statut ?? 'actif') === 'actif') {
            $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

            DB::table('password_reset_tokens')->updateOrInsert(
                ['identifiant' => $user->email],
                ['token' => Hash::make($code), 'created_at' => now(), 'tentatives' => 0],
            );

            Mail::to($user->email)->send(new CodeReinitialisation($user->nom, $code, self::VALIDITE_MINUTES));
        }

        return response()->json(['message' => __("Si un compte est associé à cet identifiant, un code de réinitialisation vient d'être envoyé à son adresse e-mail.")]);
    }

    public function reinitialiser(Request $request): JsonResponse
    {
        $data = $request->validate([
            'identifiant' => ['required', 'string', 'max:190'],
            'code' => ['required', 'digits:6'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);

        $user = $this->trouver($data['identifiant']);
        $ligne = $user?->email ? DB::table('password_reset_tokens')->where('identifiant', $user->email)->first() : null;

        $refus = response()->json(['message' => __('Code invalide ou expiré. Demandez un nouveau code.'), 'code' => 'code_invalide'], 422);

        if (! $ligne || now()->diffInMinutes($ligne->created_at, true) > self::VALIDITE_MINUTES) {
            $ligne && DB::table('password_reset_tokens')->where('identifiant', $user->email)->delete();

            return $refus;
        }

        if (! Hash::check($data['code'], $ligne->token)) {
            // Cinq essais ratés : le code est détruit, il faut en redemander un.
            if ($ligne->tentatives + 1 >= self::ESSAIS_MAX) {
                DB::table('password_reset_tokens')->where('identifiant', $user->email)->delete();
            } else {
                DB::table('password_reset_tokens')->where('identifiant', $user->email)->increment('tentatives');
            }

            return $refus;
        }

        $user->forceFill(['password' => $data['password']])->save();
        DB::table('password_reset_tokens')->where('identifiant', $user->email)->delete();
        $user->tokens()->delete(); // toutes les sessions ouvertes sont fermées
        JournalActivite::enregistrer($user, 'mot_de_passe_reinitialise', 'utilisateur', ['user_id' => $user->id]);

        return response()->json(['message' => __('Votre mot de passe a été modifié. Connectez-vous avec le nouveau.')]);
    }

    private function trouver(string $identifiant): ?User
    {
        $identifiant = trim($identifiant);

        return User::query()
            ->where(fn ($q) => $q
                ->where('email', mb_strtolower($identifiant))
                ->orWhere('telephone', User::normaliserTelephone($identifiant)))
            ->first();
    }
}
