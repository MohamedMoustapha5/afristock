<?php

use App\Support\Permissions;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Les permissions d'un rôle sont copiées dans la base à la création de l'entreprise : quand le catalogue
 * (App\Support\Permissions) s'enrichit, les entreprises existantes doivent être mises à niveau.
 * Seuls les 4 rôles système sont touchés.
 */
return new class extends Migration
{
    public function up(): void
    {
        foreach (Permissions::ROLES as $code => $definition) {
            DB::table('roles')
                ->where('code', $code)
                ->update(['permissions' => json_encode($definition['permissions']), 'updated_at' => now()]);
        }
    }

    public function down(): void
    {
        // Pas de retour en arrière : l'ancien catalogue n'est pas conservé.
    }
};
