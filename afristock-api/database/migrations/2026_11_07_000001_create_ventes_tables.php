<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('clients', function (Blueprint $table) {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('entreprise_id')->constrained('entreprises')->cascadeOnDelete();
            $table->string('nom');
            $table->string('telephone')->nullable();
            $table->string('adresse')->nullable();
            $table->unsignedBigInteger('solde_dette')->default(0); // FCFA dus par le client
            $table->timestamps();

            $table->index(['entreprise_id', 'nom']);
        });

        Schema::table('parametres', function (Blueprint $table) {
            // Dernier numéro de facture attribué ; incrémenté sous verrou à chaque vente (VEN-04).
            $table->unsignedInteger('compteur_ventes')->default(0);
        });

        Schema::create('ventes', function (Blueprint $table) {
            $table->id();
            $table->uuid('uuid')->unique(); // idempotence : une vente rejouée n'est enregistrée qu'une fois
            $table->foreignId('entreprise_id')->constrained('entreprises')->cascadeOnDelete();
            $table->foreignId('client_id')->nullable()->constrained('clients')->nullOnDelete();
            $table->foreignId('user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('numero'); // FAC-00001
            $table->timestamp('date');
            $table->unsignedInteger('sous_total');   // somme des lignes, TTC
            $table->unsignedInteger('remise')->default(0); // remise globale
            $table->unsignedInteger('total');        // à payer, TTC
            $table->decimal('taux_tva', 5, 2);       // taux appliqué à cette vente (figé)
            $table->unsignedInteger('tva');          // part de TVA incluse dans le total
            $table->unsignedInteger('montant_paye')->default(0);
            // impayee | partiellement_payee | soldee | annulee
            $table->string('statut');
            $table->string('motif_annulation')->nullable();
            $table->timestamp('annulee_le')->nullable();
            $table->foreignId('annulee_par')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();

            $table->unique(['entreprise_id', 'numero']);
            $table->index(['entreprise_id', 'date']);
            $table->index(['entreprise_id', 'statut']);
        });

        Schema::create('lignes_vente', function (Blueprint $table) {
            $table->id();
            $table->foreignId('vente_id')->constrained('ventes')->cascadeOnDelete();
            $table->foreignId('produit_id')->nullable()->constrained('produits')->nullOnDelete();
            $table->string('designation'); // nom du produit au moment de la vente (figé)
            $table->string('unite', 30);
            $table->decimal('quantite', 14, 3);
            $table->unsignedInteger('prix_unitaire');
            $table->unsignedInteger('remise')->default(0);
            $table->unsignedInteger('total');
        });

        Schema::create('paiements', function (Blueprint $table) {
            $table->id();
            $table->foreignId('entreprise_id')->constrained('entreprises')->cascadeOnDelete();
            $table->foreignId('vente_id')->constrained('ventes')->cascadeOnDelete();
            $table->string('mode'); // especes | mtn_momo | orange_money
            $table->unsignedInteger('montant');
            $table->string('reference')->nullable(); // n° de transaction Mobile Money
            $table->timestamp('date');
            $table->timestamps();

            $table->index(['entreprise_id', 'date']);
        });

        Schema::create('dettes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('entreprise_id')->constrained('entreprises')->cascadeOnDelete();
            $table->foreignId('client_id')->constrained('clients')->cascadeOnDelete();
            $table->foreignId('vente_id')->unique()->constrained('ventes')->cascadeOnDelete();
            $table->unsignedInteger('montant_initial');
            $table->unsignedInteger('reste_a_payer');
            $table->date('date_echeance')->nullable();
            $table->string('statut')->default('ouverte'); // ouverte | soldee | annulee
            $table->timestamps();

            $table->index(['entreprise_id', 'client_id', 'statut']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('dettes');
        Schema::dropIfExists('paiements');
        Schema::dropIfExists('lignes_vente');
        Schema::dropIfExists('ventes');
        Schema::table('parametres', fn (Blueprint $table) => $table->dropColumn('compteur_ventes'));
        Schema::dropIfExists('clients');
    }
};
