<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;

/** E-mail contenant le code à six chiffres pour réinitialiser un mot de passe (UTI-02). */
class CodeReinitialisation extends Mailable
{
    public function __construct(public readonly string $nom, public readonly string $code, public readonly int $minutes) {}

    public function envelope(): Envelope
    {
        return new Envelope(subject: __('Code de réinitialisation AfriStock'));
    }

    public function content(): Content
    {
        return new Content(view: 'emails.code-reinitialisation');
    }
}
