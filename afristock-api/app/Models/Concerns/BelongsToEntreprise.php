<?php

namespace App\Models\Concerns;

use App\Models\Entreprise;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\Auth;

/**
 * Isolation multi-tenant (NF-04) : toute requête faite par un utilisateur connecté est
 * automatiquement limitée à son entreprise, et `entreprise_id` est rempli à la création.
 *
 * Hors requête authentifiée (console, seeders, jobs) aucun filtre n'est appliqué :
 * ces contextes doivent filtrer explicitement.
 */
trait BelongsToEntreprise
{
    protected static function bootBelongsToEntreprise(): void
    {
        static::addGlobalScope('entreprise', function (Builder $query) {
            $entrepriseId = Auth::user()?->entreprise_id;
            if ($entrepriseId !== null) {
                $query->where($query->getModel()->getTable().'.entreprise_id', $entrepriseId);
            }
        });

        static::creating(function ($model) {
            $model->entreprise_id ??= Auth::user()?->entreprise_id;
        });
    }

    public function entreprise(): BelongsTo
    {
        return $this->belongsTo(Entreprise::class);
    }
}
