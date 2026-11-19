<?php

namespace App\Models;

use App\Models\Concerns\BelongsToEntreprise;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['entreprise_id', 'user_id', 'action', 'entite', 'details'])]
class JournalActivite extends Model
{
    use BelongsToEntreprise;

    protected $table = 'journal_activite';

    public $timestamps = false;

    protected function casts(): array
    {
        return ['details' => 'array', 'date_heure' => 'datetime'];
    }

    public static function enregistrer(?User $user, string $action, ?string $entite = null, array $details = []): void
    {
        if (! $user?->entreprise_id) {
            return;
        }

        static::create([
            'entreprise_id' => $user->entreprise_id,
            'user_id' => $user->id,
            'action' => $action,
            'entite' => $entite,
            'details' => $details ?: null,
        ]);
    }
}
