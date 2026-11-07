<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('remboursements', function (Blueprint $table) {
            $table->id();
            // Un paiement du client peut solder plusieurs dettes : une ligne par dette touchée,
            // toutes regroupées par le même `operation_uuid` (identifiant de l'opération, rejouable sans doublon).
            $table->uuid('operation_uuid')->index();
            $table->foreignId('entreprise_id')->constrained('entreprises')->cascadeOnDelete();
            $table->foreignId('client_id')->constrained('clients')->cascadeOnDelete();
            $table->foreignId('dette_id')->constrained('dettes')->cascadeOnDelete();
            $table->foreignId('user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->unsignedInteger('montant');        // part de cette ligne, en FCFA
            $table->string('mode');                    // especes | mtn_momo | orange_money
            $table->string('reference')->nullable();   // n° de transaction Mobile Money
            $table->timestamp('date');
            $table->timestamps();

            $table->index(['entreprise_id', 'date']);
            $table->index(['client_id', 'date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('remboursements');
    }
};
