<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/** Type d'activité choisi à l'inscription (boutique, boulangerie, quincaillerie, autre) : sert aux statistiques de la console. */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('entreprises', function (Blueprint $table) {
            $table->string('type_activite', 30)->nullable()->after('niu');
        });
    }

    public function down(): void
    {
        Schema::table('entreprises', function (Blueprint $table) {
            $table->dropColumn('type_activite');
        });
    }
};
