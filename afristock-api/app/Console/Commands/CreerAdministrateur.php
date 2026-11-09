<?php

namespace App\Console\Commands;

use App\Models\User;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Validator;

class CreerAdministrateur extends Command
{
    protected $signature = 'afristock:creer-admin {email : adresse e-mail de connexion} {nom : nom affiché} {--password= : mot de passe (demandé si absent)}';

    protected $description = 'Crée (ou met à jour) un administrateur de la console /admin';

    public function handle(): int
    {
        $mot = $this->option('password') ?: $this->secret('Mot de passe (8 caractères minimum)');

        $validation = Validator::make(
            ['email' => $this->argument('email'), 'password' => $mot],
            ['email' => ['required', 'email'], 'password' => ['required', 'string', 'min:8']],
        );
        if ($validation->fails()) {
            foreach ($validation->errors()->all() as $erreur) {
                $this->error($erreur);
            }

            return self::FAILURE;
        }

        $user = User::firstOrNew(['email' => mb_strtolower($this->argument('email'))]);
        if ($user->exists && ! $user->is_platform_admin) {
            $this->error('Cette adresse appartient déjà à un compte d\'entreprise : utilisez une autre adresse.');

            return self::FAILURE;
        }

        $user->forceFill([
            'nom' => $this->argument('nom'),
            'password' => $mot,
            'is_platform_admin' => true,
            'statut' => 'actif',
            'entreprise_id' => null,
            'role_id' => null,
        ])->save();

        $this->info('Administrateur prêt : '.$user->email.' (console : /admin)');

        return self::SUCCESS;
    }
}
