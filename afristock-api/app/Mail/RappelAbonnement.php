<?php

namespace App\Mail;

use App\Models\Abonnement;
use App\Models\Entreprise;
use App\Services\AbonnementService;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;

/** E-mail au gérant : l'abonnement (ou l'essai) se termine bientôt, et comment le renouveler. */
class RappelAbonnement extends Mailable
{
    public function __construct(
        public readonly string $nom,
        public readonly Entreprise $entreprise,
        public readonly Abonnement $abonnement,
        public readonly int $jours,
    ) {}

    public function envelope(): Envelope
    {
        return new Envelope(subject: $this->jours <= 0
            ? __('Votre abonnement AfriStock se termine aujourd\'hui')
            : trans_choice('{1} Votre abonnement AfriStock se termine demain|[2,*] Votre abonnement AfriStock se termine dans :jours jours', $this->jours, ['jours' => $this->jours]));
    }

    public function content(): Content
    {
        return new Content(view: 'emails.rappel-abonnement', with: [
            'infos' => app(AbonnementService::class)->infos($this->entreprise),
        ]);
    }
}
