<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('users', function (Blueprint $table) {
            $table->id();
            // null pour l'administrateur de la plateforme (console Filament)
            $table->foreignId('entreprise_id')->nullable()->constrained('entreprises')->cascadeOnDelete();
            $table->foreignId('role_id')->nullable()->constrained('roles')->nullOnDelete();
            $table->string('nom');
            $table->string('email')->nullable()->unique();
            $table->string('telephone')->nullable()->unique();
            $table->string('password');
            $table->string('statut')->default('actif'); // actif | desactive
            $table->boolean('is_platform_admin')->default(false);
            $table->timestamp('derniere_connexion')->nullable();
            $table->rememberToken();
            $table->timestamps();
        });

        Schema::create('journal_activite', function (Blueprint $table) {
            $table->id();
            $table->foreignId('entreprise_id')->constrained('entreprises')->cascadeOnDelete();
            $table->foreignId('user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('action');
            $table->string('entite')->nullable();
            $table->json('details')->nullable();
            $table->timestamp('date_heure')->useCurrent();

            $table->index(['entreprise_id', 'date_heure']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('journal_activite');
        Schema::dropIfExists('users');
    }
};
