<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['id', 'entreprise_id', 'plan_id', 'montant', 'devise', 'statut', 'saspay_session_id', 'checkout_url', 'paye_le', 'verifie_le'])]
class PaiementAbonnement extends Model
{
    protected $table = 'paiements_abonnement';

    public $incrementing = false;

    protected $keyType = 'string';

    protected function casts(): array
    {
        return ['paye_le' => 'datetime', 'verifie_le' => 'datetime'];
    }

    public function entreprise(): BelongsTo
    {
        return $this->belongsTo(Entreprise::class);
    }

    public function plan(): BelongsTo
    {
        return $this->belongsTo(PlanAbonnement::class, 'plan_id');
    }
}
