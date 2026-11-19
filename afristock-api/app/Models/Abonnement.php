<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['entreprise_id', 'plan_id', 'date_debut', 'date_fin', 'statut', 'mode_paiement'])]
class Abonnement extends Model
{
    protected function casts(): array
    {
        return ['date_debut' => 'date', 'date_fin' => 'date'];
    }

    public function entreprise(): BelongsTo
    {
        return $this->belongsTo(Entreprise::class);
    }

    public function plan(): BelongsTo
    {
        return $this->belongsTo(PlanAbonnement::class, 'plan_id');
    }

    /** Un abonnement donne accès tant qu'il est en cours (essai, actif ou en retard de paiement toléré). */
    public function donneAcces(): bool
    {
        return in_array($this->statut, ['essai', 'actif', 'en_retard'], true)
            && $this->date_fin->endOfDay()->isFuture();
    }
}
