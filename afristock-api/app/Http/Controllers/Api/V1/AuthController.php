<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Middleware\EnsureCompteActif;
use App\Http\Resources\UserResource;
use App\Models\JournalActivite;
use App\Models\User;
use App\Services\InscriptionService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    /** UTI-01 : création de l'entreprise, de ses rôles, du propriétaire et de l'essai gratuit. */
    public function register(Request $request, InscriptionService $inscription): JsonResponse
    {
        $request->merge(['telephone' => User::normaliserTelephone($request->input('telephone'))]);

        $data = $request->validate([
            'entreprise_nom' => ['required', 'string', 'max:150'],
            'niu' => ['nullable', 'string', 'max:50'],
            'type_activite' => ['nullable', 'in:boutique,boulangerie,quincaillerie,autre'],
            'nom' => ['required', 'string', 'max:150'],
            'email' => ['nullable', 'email:rfc', 'max:190', 'required_without:telephone', 'unique:users,email'],
            'telephone' => ['nullable', 'string', 'max:20', 'required_without:email', 'unique:users,telephone'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);

        $user = $inscription->creerEntreprise($data);

        JournalActivite::enregistrer($user, 'inscription', 'entreprise', ['entreprise_id' => $user->entreprise_id]);

        return $this->reponseAvecJeton($user, 201);
    }

    /** UTI-02 : connexion par e-mail ou téléphone. */
    public function login(Request $request): JsonResponse
    {
        $data = $request->validate([
            'identifiant' => ['required', 'string'],
            'password' => ['required', 'string'],
        ]);

        $identifiant = trim($data['identifiant']);
        $user = User::query()
            ->where(fn ($q) => $q
                ->where('email', mb_strtolower($identifiant))
                ->orWhere('telephone', User::normaliserTelephone($identifiant)))
            ->first();

        if (! $user || ! Hash::check($data['password'], $user->password)) {
            return response()->json(['message' => __('Identifiants invalides.'), 'code' => 'identifiants_invalides'], 401);
        }

        // Mot de passe juste mais accès refusé : si c'est l'abonnement, la réponse explique comment le renouveler.
        if ($refus = EnsureCompteActif::reponseRefus($user)) {
            $corps = $refus->getData(true);
            if (($corps['motif'] ?? null) === EnsureCompteActif::ABONNEMENT_EXPIRE
                && $user->role?->code === 'proprietaire') {
                $corps['jeton_renouvellement'] = $user->createToken(
                    'renouvellement-abonnement',
                    ['abonnement:payer'],
                    now()->addHour(),
                )->plainTextToken;
                $refus->setData($corps);
            }

            return $refus;
        }

        $user->forceFill(['derniere_connexion' => now()])->save();
        JournalActivite::enregistrer($user, 'connexion');

        return $this->reponseAvecJeton($user);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(['message' => __('Déconnecté.')]);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json($this->profil($request->user()));
    }

    private function reponseAvecJeton(User $user, int $status = 200): JsonResponse
    {
        $token = $user->createToken('mobile')->plainTextToken;

        return response()->json(['token' => $token] + $this->profil($user), $status);
    }

    private function profil(User $user): array
    {
        $user->load(['role', 'entreprise.parametre']);
        $abonnement = $user->entreprise->abonnementCourant()?->load('plan');

        return [
            'user' => new UserResource($user),
            'entreprise' => $user->entreprise->only(['id', 'nom', 'adresse', 'telephone', 'niu', 'devise', 'statut']) + ['logo_url' => ImageController::urlLogo($user->entreprise)],
            'abonnement' => $abonnement ? [
                'statut' => $abonnement->statut,
                'plan' => $abonnement->plan->nom,
                'date_fin' => $abonnement->date_fin->toDateString(),
            ] : null,
        ];
    }
}
