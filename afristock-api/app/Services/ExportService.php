<?php

namespace App\Services;

use Dompdf\Dompdf;
use Dompdf\Options;
use PhpOffice\PhpSpreadsheet\Cell\Coordinate;
use PhpOffice\PhpSpreadsheet\Cell\DataType;
use PhpOffice\PhpSpreadsheet\Spreadsheet;
use PhpOffice\PhpSpreadsheet\Style\Alignment;
use PhpOffice\PhpSpreadsheet\Style\Fill;
use PhpOffice\PhpSpreadsheet\Writer\Xlsx;

/** RAP-04 : exporte un rapport (`titre`, `periode`, `sections`) en PDF ou en classeur Excel. */
class ExportService
{
    public function pdf(array $rapport, string $entreprise): string
    {
        $options = new Options;
        $options->set('defaultFont', 'DejaVu Sans');
        $options->set('isRemoteEnabled', false);

        $dompdf = new Dompdf($options);
        $dompdf->loadHtml(view('rapports.export', ['rapport' => $rapport, 'entreprise' => $entreprise])->render(), 'UTF-8');
        $dompdf->setPaper('A4', 'landscape');
        $dompdf->render();

        return $dompdf->output();
    }

    /** Une feuille par section ; les montants sont de vrais nombres (sommes et filtres possibles dans Excel). */
    public function xlsx(array $rapport, string $entreprise): string
    {
        $classeur = new Spreadsheet;
        $classeur->removeSheetByIndex(0);

        foreach ($rapport['sections'] as $i => $section) {
            $feuille = $classeur->createSheet($i);
            // Excel limite le nom d'une feuille à 31 caractères et refuse certains symboles.
            $feuille->setTitle(mb_substr(preg_replace('/[\\\\\/\?\*\[\]:\']/', ' ', $section['titre']), 0, 31));

            $feuille->setCellValueExplicit('A1', $entreprise.' — '.$rapport['titre'], DataType::TYPE_STRING);
            $feuille->setCellValueExplicit('A2', $rapport['periode'], DataType::TYPE_STRING);
            $feuille->getStyle('A1')->getFont()->setBold(true)->setSize(14);
            $feuille->getStyle('A2')->getFont()->setItalic(true);

            $ligne = 4;
            foreach ($section['colonnes'] as $c => [$libelle]) {
                $feuille->setCellValueExplicit([$c + 1, $ligne], $libelle, DataType::TYPE_STRING);
            }
            $entete = 'A'.$ligne.':'.Coordinate::stringFromColumnIndex(count($section['colonnes'])).$ligne;
            $feuille->getStyle($entete)->getFont()->setBold(true);
            $feuille->getStyle($entete)->getFill()->setFillType(Fill::FILL_SOLID)->getStartColor()->setRGB('E8F1FF');

            $ecrire = function (array $valeurs, int $l, bool $gras) use ($feuille, $section) {
                foreach ($valeurs as $c => $v) {
                    $type = $section['colonnes'][$c][1];
                    $cellule = [$c + 1, $l];
                    if (in_array($type, ['fcfa', 'nombre'], true) && is_numeric($v)) {
                        $feuille->setCellValueExplicit($cellule, $v + 0, DataType::TYPE_NUMERIC);
                        $feuille->getStyle($cellule)->getNumberFormat()->setFormatCode($type === 'fcfa' ? '#,##0 "FCFA"' : '#,##0.###');
                        $feuille->getStyle($cellule)->getAlignment()->setHorizontal(Alignment::HORIZONTAL_RIGHT);
                    } else {
                        // Texte brut : un contenu comme « =SOMME(...) » ne doit jamais être interprété comme une formule.
                        $feuille->setCellValueExplicit($cellule, (string) $v, DataType::TYPE_STRING);
                    }
                    if ($gras) {
                        $feuille->getStyle($cellule)->getFont()->setBold(true);
                    }
                }
            };

            foreach ($section['lignes'] as $valeurs) {
                $ecrire($valeurs, ++$ligne, false);
            }
            if (isset($section['total'])) {
                $ecrire($section['total'], ++$ligne, true);
            }

            foreach (range(1, count($section['colonnes'])) as $col) {
                $feuille->getColumnDimensionByColumn($col)->setAutoSize(true);
            }
            $feuille->freezePane('A5');
        }

        $classeur->setActiveSheetIndex(0);
        $flux = fopen('php://temp', 'w+');
        (new Xlsx($classeur))->save($flux);
        rewind($flux);
        $contenu = stream_get_contents($flux);
        fclose($flux);

        return $contenu;
    }
}
