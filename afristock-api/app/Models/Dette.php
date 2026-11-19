<?php

namespace App\Models;

use App\Models\Concerns\BelongsToEntreprise;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['entreprise_id', 'client_id', 'vente_id', 'montant_initial', 'reste_a_payer', 'date_echeance', 'statut'])]
class Dette extends Model
{
    use BelongsToEntreprise;

    public const OUVERTE = 'ouverte';
    public const SOLDEE = 'soldee';
    public const ANNULEE = 'annulee';

    protected function casts(): array
    {
        return ['montant_initial' => 'integer', 'reste_a_payer' => 'integer', 'date_echeance' => 'date'];
    }

    /** Dettes ouvertes dont l'échéance est dépassée (échéance saisie, ou date de l'achat + délai des Paramètres). */
    public function scopeEchues($q)
    {
        return $q->where('statut', self::OUVERTE)->where(fn ($w) => $w->where('date_echeance', '<', today())
            ->orWhereHas('vente', fn ($v) => $v->where('date', '<=', now()->subDays(Parametre::delaiDette()))));
    }

    /** Date d'échéance effective de cette dette. */
    public function echeance(?int $delai = null): \Illuminate\Support\Carbon
    {
        return $this->date_echeance ?? $this->vente->date->copy()->addDays($delai ?? Parametre::delaiDette())->startOfDay();
    }

    public function client(): BelongsTo
    {
        return $this->belongsTo(Client::class);
    }

    public function vente(): BelongsTo
    {
        return $this->belongsTo(Vente::class);
    }
}
