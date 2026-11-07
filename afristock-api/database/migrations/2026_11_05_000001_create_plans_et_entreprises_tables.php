<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('plans_abonnement', function (Blueprint $table) {
            $table->id();
            $table->string('code')->unique();
            $table->string('nom');
            $table->unsignedInteger('prix_mensuel')->default(0); // FCFA, à fixer après étude de marché
            $table->unsignedInteger('max_utilisateurs')->nullable(); // null = illimité
            $table->unsignedInteger('max_produits')->nullable();
            $table->unsignedSmallInteger('duree_essai_jours')->nullable(); // ADM-03
            $table->json('fonctionnalites')->nullable();
            $table->boolean('actif')->default(true);
            $table->timestamps();
        });

        Schema::create('entreprises', function (Blueprint $table) {
            $table->id();
            $table->string('nom');
            $table->string('logo')->nullable();
            $table->string('adresse')->nullable();
            $table->string('telephone')->nullable();
            $table->string('niu')->nullable();
            $table->char('devise', 3)->default('XAF');
            $table->string('statut')->default('active'); // active | suspendue
            $table->timestamps();
        });

        Schema::create('parametres', function (Blueprint $table) {
            $table->id();
            $table->foreignId('entreprise_id')->unique()->constrained('entreprises')->cascadeOnDelete();
            $table->decimal('taux_tva', 5, 2)->default(19.25);
            $table->string('prefixe_facture', 10)->default('FAC');
            $table->string('modele_facture')->default('standard');
            $table->text('mentions_legales')->nullable();
            $table->decimal('seuil_alerte_defaut', 14, 3)->default(5);
            $table->timestamps();
        });

        Schema::create('abonnements', function (Blueprint $table) {
            $table->id();
            $table->foreignId('entreprise_id')->constrained('entreprises')->cascadeOnDelete();
            $table->foreignId('plan_id')->constrained('plans_abonnement');
            $table->date('date_debut');
            $table->date('date_fin');
            $table->string('statut')->default('essai'); // essai|actif|en_retard|suspendu|expire|resilie
            $table->string('mode_paiement')->nullable();
            $table->timestamps();

            $table->index(['entreprise_id', 'date_fin']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('abonnements');
        Schema::dropIfExists('parametres');
        Schema::dropIfExists('entreprises');
        Schema::dropIfExists('plans_abonnement');
    }
};
