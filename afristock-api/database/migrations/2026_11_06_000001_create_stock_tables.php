<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('categories', function (Blueprint $table) {
            $table->id();
            $table->foreignId('entreprise_id')->constrained('entreprises')->cascadeOnDelete();
            $table->string('nom');
            $table->string('description')->nullable();
            $table->timestamps();

            $table->unique(['entreprise_id', 'nom']);
        });

        Schema::create('produits', function (Blueprint $table) {
            $table->id();
            // uuid généré côté appareil pour le mode hors-ligne (Sprint 6)
            $table->uuid('uuid')->unique();
            $table->foreignId('entreprise_id')->constrained('entreprises')->cascadeOnDelete();
            $table->foreignId('categorie_id')->nullable()->constrained('categories')->nullOnDelete();
            $table->string('reference')->nullable();
            $table->string('nom');
            $table->string('unite', 30)->default('pièce');
            $table->unsignedInteger('prix_achat')->default(0);  // FCFA
            $table->unsignedInteger('prix_vente')->default(0);  // FCFA
            $table->decimal('stock_actuel', 14, 3)->default(0);
            $table->decimal('seuil_alerte', 14, 3)->default(0);
            $table->string('photo')->nullable();
            $table->boolean('actif')->default(true);
            $table->timestamps();

            $table->unique(['entreprise_id', 'reference']);
            $table->index(['entreprise_id', 'actif']);
            $table->index(['entreprise_id', 'nom']);
        });

        Schema::create('mouvements_stock', function (Blueprint $table) {
            $table->id();
            $table->uuid('uuid')->unique(); // idempotence des opérations rejouées (NOT-03)
            $table->foreignId('entreprise_id')->constrained('entreprises')->cascadeOnDelete();
            $table->foreignId('produit_id')->constrained('produits')->cascadeOnDelete();
            $table->foreignId('user_id')->nullable()->constrained('users')->nullOnDelete();
            // entree | sortie_vente | ajustement | retour | casse
            $table->string('type');
            $table->decimal('quantite', 14, 3);     // signée : + entre en stock, - en sort
            $table->decimal('stock_apres', 14, 3);
            $table->unsignedInteger('prix_achat')->nullable();
            $table->string('motif')->nullable();
            $table->timestamp('date')->useCurrent();
            $table->timestamps();

            $table->index(['entreprise_id', 'produit_id', 'date']);
            $table->index(['entreprise_id', 'type']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('mouvements_stock');
        Schema::dropIfExists('produits');
        Schema::dropIfExists('categories');
    }
};
