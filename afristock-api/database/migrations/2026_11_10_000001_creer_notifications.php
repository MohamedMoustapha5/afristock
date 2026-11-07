<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Une ligne par destinataire : chacun lit et archive ses notifications indépendamment.
        // Le texte n'est pas stocké : `type` + `donnees` permettent à l'application de l'écrire dans la langue de l'utilisateur.
        Schema::create('notifications_app', function (Blueprint $table) {
            $table->id();
            $table->foreignId('entreprise_id')->constrained('entreprises')->cascadeOnDelete();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->string('type', 30);       // rupture | stock_bas | dette_echue
            $table->string('cle', 100);       // évite les doublons (ex. « dette:12 »)
            $table->json('donnees');
            $table->timestamp('lue_le')->nullable();
            $table->timestamp('created_at')->useCurrent();

            $table->unique(['user_id', 'cle']);
            $table->index(['user_id', 'lue_le']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('notifications_app');
    }
};
