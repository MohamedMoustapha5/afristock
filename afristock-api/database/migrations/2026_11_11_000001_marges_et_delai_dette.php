<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // RAP-05 : le prix d'achat est figé sur chaque ligne au moment de la vente (une marge ne doit pas changer
        // quand le prix d'achat du produit change plus tard).
        Schema::table('lignes_vente', function (Blueprint $table) {
            $table->unsignedInteger('prix_achat')->nullable()->after('prix_unitaire');
        });
        // Ventes déjà faites : on retient le prix d'achat actuel du produit, faute de mieux.
        DB::statement('UPDATE lignes_vente SET prix_achat = (SELECT p.prix_achat FROM produits p WHERE p.id = lignes_vente.produit_id)');

        // Délai (en jours) au-delà duquel une dette est « échue » (notification).
        Schema::table('parametres', function (Blueprint $table) {
            $table->unsignedSmallInteger('delai_dette_jours')->default(30);
        });
    }

    public function down(): void
    {
        Schema::table('lignes_vente', fn (Blueprint $table) => $table->dropColumn('prix_achat'));
        Schema::table('parametres', fn (Blueprint $table) => $table->dropColumn('delai_dette_jours'));
    }
};
