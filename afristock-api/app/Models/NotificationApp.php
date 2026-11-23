<?php

namespace App\Models;

use App\Models\Concerns\BelongsToEntreprise;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

/** Notification affichée dans l'application (NOT-01). Table `notifications_app` (`notifications` est réservée à Laravel). */
#[Fillable(['entreprise_id', 'user_id', 'type', 'cle', 'donnees', 'lue_le'])]
class NotificationApp extends Model
{
    use BelongsToEntreprise;

    public const RUPTURE = 'rupture';
    public const STOCK_BAS = 'stock_bas';
    public const DETTE_ECHUE = 'dette_echue';
    public const ABONNEMENT_FIN = 'abonnement_fin';

    protected $table = 'notifications_app';

    public const UPDATED_AT = null;

    protected function casts(): array
    {
        return ['donnees' => 'array', 'lue_le' => 'datetime', 'created_at' => 'datetime'];
    }
}
