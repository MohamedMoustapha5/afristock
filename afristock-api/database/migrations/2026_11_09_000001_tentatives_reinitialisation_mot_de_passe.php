<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Nombre d'essais ratés sur le code en cours : au-delà de 5, le code est détruit.
        Schema::table('password_reset_tokens', function (Blueprint $table) {
            $table->unsignedSmallInteger('tentatives')->default(0);
        });
    }

    public function down(): void
    {
        Schema::table('password_reset_tokens', fn (Blueprint $table) => $table->dropColumn('tentatives'));
    }
};
