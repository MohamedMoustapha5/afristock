<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('paiements_abonnement', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignId('entreprise_id')->constrained('entreprises')->cascadeOnDelete();
            $table->foreignId('plan_id')->constrained('plans_abonnement');
            $table->unsignedInteger('montant');
            $table->char('devise', 3);
            $table->string('statut')->default('initialisation');
            $table->string('saspay_session_id')->nullable()->unique();
            $table->string('checkout_url')->nullable();
            $table->timestamp('paye_le')->nullable();
            $table->timestamp('verifie_le')->nullable();
            $table->timestamps();

            $table->index(['entreprise_id', 'statut']);
            $table->index(['statut', 'verifie_le']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('paiements_abonnement');
    }
};
