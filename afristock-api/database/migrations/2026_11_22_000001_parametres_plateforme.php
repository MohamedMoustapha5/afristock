<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Réglages de la plateforme AfriStock elle-même (pas d'une entreprise) : les moyens par lesquels
 * les entreprises paient leur abonnement. Une seule ligne, modifiée depuis la console.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('parametres_plateforme', function (Blueprint $table) {
            $table->id();
            $table->string('momo_numero', 20)->nullable();
            $table->string('momo_titulaire', 100)->nullable();
            $table->string('orange_numero', 20)->nullable();
            $table->string('orange_titulaire', 100)->nullable();
            $table->string('whatsapp', 20)->nullable();
            $table->text('instructions')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('parametres_plateforme');
    }
};
