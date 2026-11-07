<?php

namespace App\Models;

use App\Models\Concerns\BelongsToEntreprise;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

#[Fillable(['uuid', 'entreprise_id', 'client_id', 'user_id', 'numero', 'date', 'sous_total', 'remise', 'total', 'taux_tva', 'tva', 'montant_paye', 'statut'])]
class Vente extends Model
{
    use BelongsToEntreprise;

    public const IMPAYEE = 'impayee';
    public const PARTIELLE = 'partiellement_payee';
    public const SOLDEE = 'soldee';
    public const ANNULEE = 'annulee';

    protected $table = 'ventes';

    protected function casts(): array
    {
        return [
            'date' => 'datetime',
            'annulee_le' => 'datetime',
            'sous_total' => 'integer',
            'remise' => 'integer',
            'total' => 'integer',
            'tva' => 'integer',
            'montant_paye' => 'integer',
            'taux_tva' => 'float',
        ];
    }

    public function lignes(): HasMany
    {
        return $this->hasMany(LigneVente::class);
    }

    public function paiements(): HasMany
    {
        return $this->hasMany(Paiement::class);
    }

    public function client(): BelongsTo
    {
        return $this->belongsTo(Client::class);
    }

    public function vendeur(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function dette(): HasOne
    {
        return $this->hasOne(Dette::class);
    }

    public function estAnnulee(): bool
    {
        return $this->statut === self::ANNULEE;
    }

    public function resteAPayer(): int
    {
        return $this->estAnnulee() ? 0 : max($this->total - $this->montant_paye, 0);
    }

    /** Total hors taxe (le total est TTC). */
    public function totalHt(): int
    {
        return $this->total - $this->tva;
    }
}
