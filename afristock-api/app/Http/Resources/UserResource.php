<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\User */
class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'nom' => $this->nom,
            'email' => $this->email,
            'telephone' => $this->telephone,
            'statut' => $this->statut,
            'derniere_connexion' => $this->derniere_connexion?->toIso8601String(),
            'role' => $this->whenLoaded('role', fn () => [
                'code' => $this->role?->code,
                'nom' => $this->role?->nom,
                'permissions' => $this->role?->permissions ?? [],
            ]),
        ];
    }
}
