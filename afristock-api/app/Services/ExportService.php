<?php

namespace App\Services;

use Dompdf\Dompdf;
use Dompdf\Options;
use OpenSpout\Common\Entity\Cell;
use OpenSpout\Common\Entity\Row;
use OpenSpout\Common\Entity\Style\Border;
use OpenSpout\Common\Entity\Style\CellAlignment;
use OpenSpout\Common\Entity\Style\Color;
use OpenSpout\Common\Entity\Style\Style;
use OpenSpout\Writer\Common\Entity\Sheet;
use OpenSpout\Writer\XLSX\Entity\SheetView;
use OpenSpout\Writer\XLSX\Options as OptionsXlsx;
use OpenSpout\Writer\XLSX\Writer;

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

    /**
     * Une feuille par section. Le classeur est écrit **au fil de l'eau** (OpenSpout) : la mémoire reste constante,
     * même pour des dizaines de milliers de lignes. Les montants sont de vrais nombres (sommes et filtres possibles).
     */
    public function xlsx(array $rapport, string $entreprise): string
    {
        $fichier = tempnam(sys_get_temp_dir(), 'afr');

        $options = new OptionsXlsx;
        $writer = new Writer($options);
        $writer->openToFile($fichier);

        $titre = (new Style)->setFontBold()->setFontSize(14);
        $italique = (new Style)->setFontItalic();
        $entete = (new Style)->setFontBold()->setBackgroundColor('E8F1FF')->setFontColor(Color::BLACK);
        $gras = (new Style)->setFontBold();
        $fcfa = (new Style)->setFormat('#,##0 "FCFA"')->setCellAlignment(CellAlignment::RIGHT);
        $nombre = (new Style)->setFormat('#,##0.###')->setCellAlignment(CellAlignment::RIGHT);
        $fcfaGras = (clone $fcfa)->setFontBold();
        $nombreGras = (clone $nombre)->setFontBold();

        foreach ($rapport['sections'] as $i => $section) {
            $feuille = $i === 0 ? $writer->getCurrentSheet() : $writer->addNewSheetAndMakeItCurrent();
            $this->preparer($feuille, $section);

            $writer->addRow(Row::fromValues([$entreprise.' — '.$rapport['titre']], $titre));
            $writer->addRow(Row::fromValues([$rapport['periode']], $italique));
            $writer->addRow(new Row([]));

            $writer->addRow(new Row(array_map(fn ($c) => Cell::fromValue((string) $c[0], $entete), $section['colonnes'])));

            foreach ($section['lignes'] as $valeurs) {
                $writer->addRow($this->ligne($section, $valeurs, $fcfa, $nombre, null));
            }
            if (isset($section['total'])) {
                $writer->addRow($this->ligne($section, $section['total'], $fcfaGras, $nombreGras, $gras));
            }
        }

        $writer->close();
        $contenu = file_get_contents($fichier);
        unlink($fichier);

        return $contenu;
    }

    /** Nom de feuille (31 caractères, sans symboles interdits), largeur des colonnes et en-tête figé. */
    private function preparer(Sheet $feuille, array $section): void
    {
        $feuille->setName(mb_substr(preg_replace('/[\\\\\/\?\*\[\]:\']/', ' ', $section['titre']), 0, 31));
        $feuille->setSheetView((new SheetView)->setFreezeRow(5));

        foreach ($section['colonnes'] as $c => [$libelle]) {
            $largeur = mb_strlen((string) $libelle);
            foreach (array_slice($section['lignes'], 0, 200) as $ligne) {
                $largeur = max($largeur, mb_strlen((string) ($ligne[$c] ?? '')) + (in_array($section['colonnes'][$c][1], ['fcfa'], true) ? 6 : 0));
            }
            $feuille->setColumnWidth(max(10, min(42, $largeur + 2)), $c + 1);
        }
    }

    /** Montants et quantités en nombres ; tout le reste en TEXTE : un nom comme « =SOMME(A1:A9) » n'est jamais une formule. */
    private function ligne(array $section, array $valeurs, Style $fcfa, Style $nombre, ?Style $texteGras): Row
    {
        $cellules = [];
        foreach ($valeurs as $c => $v) {
            $type = $section['colonnes'][$c][1];
            if (in_array($type, ['fcfa', 'nombre'], true) && is_numeric($v)) {
                $cellules[] = Cell::fromValue($v + 0, $type === 'fcfa' ? $fcfa : $nombre);
            } else {
                $cellules[] = new Cell\StringCell((string) $v, $texteGras);
            }
        }

        return new Row($cellules);
    }
}
