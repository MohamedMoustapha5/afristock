<?php

namespace App\Models;

use App\Models\Concerns\BelongsToEntreprise;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['operation_uuid', 'entreprise_id', 'client_id', 'dette_id', 'user_id', 'montant', 'mode', 'reference', 'date'])]
class Remboursement extends Model
{
    use BelongsToEntreprise;

    protected function casts(): array
    {
        return ['date' => 'datetime', 'montant' => 'integer'];
    }

    public function dette(): BelongsTo
    {
        return $this->belongsTo(Dette::class);
    }

    public function client(): BelongsTo
    {
        return $this->belongsTo(Client::class);
    }

    public function utilisateur(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }
}
