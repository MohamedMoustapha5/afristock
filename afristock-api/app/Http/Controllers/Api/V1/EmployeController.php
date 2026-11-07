<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\JournalActivite;
use App\Models\User;
use App\Support\Permissions;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

/** UTI-03 / UTI-04 : comptes employés gérés par le propriétaire. */
class EmployeController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $employes = $request->user()->entreprise->users()->with('role')->orderBy('nom')->get();

        return response()->json(['data' => UserResource::collection($employes)]);
    }

    public function store(Request $request): JsonResponse
    {
        $request->merge(['telephone' => User::normaliserTelephone($request->input('telephone'))]);

        $data = $request->validate([
            'nom' => ['required', 'string', 'max:150'],
            'email' => ['nullable', 'email:rfc', 'max:190', 'required_without:telephone', 'unique:users,email'],
            'telephone' => ['nullable', 'string', 'max:20', 'required_without:email', 'unique:users,telephone'],
            'password' => ['required', 'string', 'min:8'],
            'role' => ['required', Rule::in(Permissions::rolesAttribuables())],
        ]);

        $entreprise = $request->user()->entreprise;
        $plan = $entreprise->abonnementCourant()?->plan;
        $actifs = $entreprise->users()->where('statut', 'actif')->count();

        if ($plan?->max_utilisateurs !== null && $actifs >= $plan->max_utilisateurs) {
            return response()->json([
                'message' => __('Votre plan :plan est limité à :max utilisateur(s).', ['plan' => $plan->nom, 'max' => $plan->max_utilisateurs]),
                'code' => 'limite_plan',
            ], 422);
        }

        $employe = User::create([
            'entreprise_id' => $entreprise->id,
            'role_id' => $entreprise->roles()->where('code', $data['role'])->value('id'),
            'nom' => $data['nom'],
            'email' => isset($data['email']) ? mb_strtolower($data['email']) : null,
            'telephone' => $data['telephone'] ?? null,
            'password' => $data['password'],
        ]);

        JournalActivite::enregistrer($request->user(), 'employe_cree', 'user', ['user_id' => $employe->id]);

        return response()->json(['data' => new UserResource($employe->load('role'))], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $employe = $request->user()->entreprise->users()->findOrFail($id);
        $proprietaire = $employe->role?->code === 'proprietaire';

        $request->merge(['telephone' => User::normaliserTelephone($request->input('telephone'))]);

        $data = $request->validate([
            'nom' => ['sometimes', 'required', 'string', 'max:150'],
            'email' => ['sometimes', 'nullable', 'email:rfc', 'max:190', Rule::unique('users', 'email')->ignore($employe->id)],
            'telephone' => ['sometimes', 'nullable', 'string', 'max:20', Rule::unique('users', 'telephone')->ignore($employe->id)],
            'password' => ['sometimes', 'string', 'min:8'],
            'role' => ['sometimes', Rule::in(Permissions::rolesAttribuables())],
            'statut' => ['sometimes', Rule::in(['actif', 'desactive'])],
        ]);

        if ($proprietaire && (isset($data['role']) || ($data['statut'] ?? 'actif') !== 'actif')) {
            throw ValidationException::withMessages([
                'role' => __('Le rôle et le statut du propriétaire ne peuvent pas être modifiés.'),
            ]);
        }

        if (isset($data['statut']) && $data['statut'] === 'desactive' && $employe->is($request->user())) {
            throw ValidationException::withMessages(['statut' => __('Vous ne pouvez pas désactiver votre propre compte.')]);
        }

        if (isset($data['role'])) {
            $data['role_id'] = $request->user()->entreprise->roles()->where('code', $data['role'])->value('id');
            unset($data['role']);
        }
        if (isset($data['email'])) {
            $data['email'] = mb_strtolower($data['email']);
        }

        $employe->update($data);

        // Un compte désactivé perd immédiatement ses sessions.
        if (($data['statut'] ?? null) === 'desactive') {
            $employe->tokens()->delete();
        }

        JournalActivite::enregistrer($request->user(), 'employe_modifie', 'user', ['user_id' => $employe->id]);

        return response()->json(['data' => new UserResource($employe->load('role'))]);
    }
}
