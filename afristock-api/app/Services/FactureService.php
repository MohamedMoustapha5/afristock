<?php

namespace App\Services;

use App\Models\Vente;
use Dompdf\Dompdf;
use Dompdf\Options;

/** Génère la facture ou le reçu PDF d'une vente (VEN-04). */
class FactureService
{
    public function pdf(Vente $vente): string
    {
        $entreprise = $vente->entreprise()->with('parametre')->firstOrFail();

        $options = new Options;
        $options->set('defaultFont', 'DejaVu Sans'); // gère les accents et les symboles
        $options->set('isRemoteEnabled', false);

        $dompdf = new Dompdf($options);
        $dompdf->loadHtml(view('factures.vente', ['vente' => $vente, 'entreprise' => $entreprise, 'logo' => app(ImageService::class)->uriDonnees($entreprise->logo)])->render(), 'UTF-8');
        $dompdf->setPaper('A4');
        $dompdf->render();

        return $dompdf->output();
    }
}
