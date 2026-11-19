<?php

namespace Tests\Feature;

use App\Models\MouvementStock;
use App\Models\Produit;
use App\Services\StockService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Concerns\CreeEntreprises;
use Tests\TestCase;

class ImagesTest extends TestCase
{
    use CreeEntreprises, RefreshDatabase;

    private string $proprio;

    private string $vendeur;

    private string $magasinier;

    private $proprioUser;

    private Produit $riz;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('local');
        $this->setUpPlans();

        [$this->proprio, $this->proprioUser] = $this->inscrire();
        $this->passerAuPlan($this->proprioUser, 'business');
        [$this->vendeur] = $this->creerEmploye($this->proprio, 'vendeur');
        [$this->magasinier] = $this->creerEmploye($this->proprio, 'magasinier');

        $this->app['auth']->forgetGuards();
        $this->app['auth']->shouldUse('web');
        $this->riz = Produit::create(['entreprise_id' => $this->proprioUser->entreprise_id, 'nom' => 'Riz 25kg', 'prix_vente' => 13500, 'prix_achat' => 11000, 'unite' => 'sac', 'seuil_alerte' => 0]);
        app(StockService::class)->enregistrer($this->riz->id, MouvementStock::ENTREE, 10, null, 'Stock initial');
    }

    private function png(int $l = 100, int $h = 60, bool $transparent = false): UploadedFile
    {
        $im = imagecreatetruecolor($l, $h);
        if ($transparent) {
            imagesavealpha($im, true);
            imagefill($im, 0, 0, imagecolorallocatealpha($im, 0, 0, 0, 127));
            imagefilledellipse($im, (int) ($l / 2), (int) ($h / 2), (int) ($l / 2), (int) ($h / 2), imagecolorallocate($im, 200, 30, 30));
        } else {
            imagefill($im, 0, 0, imagecolorallocate($im, 20, 120, 220));
        }
        $chemin = tempnam(sys_get_temp_dir(), 'img').'.png';
        imagepng($im, $chemin);

        return new UploadedFile($chemin, 'photo.png', 'image/png', null, true);
    }

    private function envoyer(string $token, string $url, UploadedFile $fichier)
    {
        $this->app['auth']->forgetGuards();

        return $this->withToken($token)->post('/api/v1/'.$url, ['image' => $fichier], ['Accept' => 'application/json']);
    }

    private function dimensions(string $contenu): array
    {
        $im = imagecreatefromstring($contenu);

        return [imagesx($im), imagesy($im)];
    }

    // ─── Photo d'un produit

    public function test_ajouter_une_photo_et_la_relire(): void
    {
        $r = $this->envoyer($this->magasinier, "produits/{$this->riz->id}/photo", $this->png())->assertOk();
        $this->assertStringContainsString("/produits/{$this->riz->id}/photo", $r->json('photo_url'));

        $liste = $this->avec($this->proprio)->getJson("/api/v1/produits/{$this->riz->id}")->assertOk();
        $this->assertNotNull($liste->json('data.photo_url'));

        $photo = $this->avec($this->vendeur)->get("/api/v1/produits/{$this->riz->id}/photo")->assertOk();
        $this->assertSame('image/jpeg', $photo->headers->get('Content-Type'));
        $this->assertSame([100, 60], $this->dimensions($photo->getContent()));
    }

    public function test_les_grandes_images_sont_reduites_et_reencodees(): void
    {
        $this->envoyer($this->proprio, "produits/{$this->riz->id}/photo", $this->png(3000, 2000))->assertOk();
        $photo = $this->avec($this->proprio)->get("/api/v1/produits/{$this->riz->id}/photo")->getContent();
        [$l, $h] = $this->dimensions($photo);
        $this->assertSame(900, max($l, $h));
        $this->assertLessThan(200 * 1024, strlen($photo));
        $this->assertStringStartsWith("\xFF\xD8", $photo, 'ré-encodée en JPEG');
    }

    public function test_remplacer_une_photo_supprime_l_ancienne(): void
    {
        $this->envoyer($this->proprio, "produits/{$this->riz->id}/photo", $this->png());
        $premiere = $this->riz->fresh()->photo;
        Storage::disk('local')->assertExists($premiere);

        $this->envoyer($this->proprio, "produits/{$this->riz->id}/photo", $this->png(50, 50));
        Storage::disk('local')->assertMissing($premiere);
        Storage::disk('local')->assertExists($this->riz->fresh()->photo);
    }

    public function test_supprimer_la_photo(): void
    {
        $this->envoyer($this->proprio, "produits/{$this->riz->id}/photo", $this->png());
        $chemin = $this->riz->fresh()->photo;

        $this->avec($this->proprio)->deleteJson("/api/v1/produits/{$this->riz->id}/photo")->assertOk()->assertJsonPath('photo_url', null);
        Storage::disk('local')->assertMissing($chemin);
        $this->avec($this->proprio)->get("/api/v1/produits/{$this->riz->id}/photo")->assertNotFound();
        $this->avec($this->proprio)->getJson("/api/v1/produits/{$this->riz->id}")->assertJsonPath('data.photo_url', null);
    }

    public function test_les_fichiers_qui_ne_sont_pas_des_images_sont_refuses(): void
    {
        $texte = UploadedFile::fake()->createWithContent('photo.png', '<?php echo "pirate"; ?>');
        $this->envoyer($this->proprio, "produits/{$this->riz->id}/photo", $texte)->assertUnprocessable();

        $svg = UploadedFile::fake()->createWithContent('logo.svg', '<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>');
        $this->envoyer($this->proprio, "produits/{$this->riz->id}/photo", $svg)->assertUnprocessable();

        $this->envoyer($this->proprio, "produits/{$this->riz->id}/photo", UploadedFile::fake()->create('trop-gros.png', 6000, 'image/png'))->assertUnprocessable();
        $this->assertNull($this->riz->fresh()->photo);
        $this->assertSame([], Storage::disk('local')->allFiles());
    }

    public function test_droits_sur_les_photos(): void
    {
        $this->envoyer($this->vendeur, "produits/{$this->riz->id}/photo", $this->png())->assertForbidden();
        $this->avec($this->vendeur)->deleteJson("/api/v1/produits/{$this->riz->id}/photo")->assertForbidden();
        $this->avec($this->comptableSansDroit())->get("/api/v1/produits/{$this->riz->id}/photo")->assertForbidden();
    }

    private function comptableSansDroit(): string
    {
        return $this->creerEmploye($this->proprio, 'comptable')[0];
    }

    public function test_isolation_entre_entreprises(): void
    {
        $this->envoyer($this->proprio, "produits/{$this->riz->id}/photo", $this->png())->assertOk();
        [$tokenB] = $this->inscrire(['entreprise_nom' => 'Autre', 'email' => 'autre@example.com']);

        $this->avec($tokenB)->get("/api/v1/produits/{$this->riz->id}/photo")->assertNotFound();
        $this->envoyer($tokenB, "produits/{$this->riz->id}/photo", $this->png())->assertNotFound();
        $this->avec($tokenB)->deleteJson("/api/v1/produits/{$this->riz->id}/photo")->assertNotFound();
        $this->app['auth']->forgetGuards();
        $this->flushHeaders();
        $this->get("/api/v1/produits/{$this->riz->id}/photo")->assertUnauthorized();
    }

    public function test_les_fichiers_sont_ranges_par_entreprise_sous_un_nom_aleatoire(): void
    {
        $this->envoyer($this->proprio, "produits/{$this->riz->id}/photo", $this->png())->assertOk();
        $chemin = $this->riz->fresh()->photo;
        $this->assertMatchesRegularExpression('#^entreprises/'.$this->proprioUser->entreprise_id.'/produits/[0-9a-f-]{36}\.jpg$#', $chemin);
    }

    // ─── Logo de l'entreprise

    public function test_logo_ajoute_lu_par_tous_les_roles_et_supprime(): void
    {
        $r = $this->envoyer($this->proprio, 'entreprise/logo', $this->png(800, 800, true))->assertOk();
        $this->assertStringContainsString('/entreprise/logo', $r->json('logo_url'));

        foreach ([$this->vendeur, $this->magasinier] as $token) {
            $logo = $this->avec($token)->get('/api/v1/entreprise/logo')->assertOk();
            $this->assertSame('image/png', $logo->headers->get('Content-Type'));
            $this->assertSame([500, 500], $this->dimensions($logo->getContent()), 'réduit à 500 px au plus');
        }
        $this->avec($this->vendeur)->getJson('/api/v1/auth/me')->assertJsonPath('entreprise.logo_url', $r->json('logo_url'));
        $this->avec($this->proprio)->getJson('/api/v1/parametres')->assertJsonPath('entreprise.logo_url', $r->json('logo_url'));

        $this->avec($this->proprio)->deleteJson('/api/v1/entreprise/logo')->assertOk()->assertJsonPath('logo_url', null);
        $this->avec($this->vendeur)->get('/api/v1/entreprise/logo')->assertNotFound();
        $this->assertSame([], Storage::disk('local')->allFiles());
    }

    public function test_le_logo_garde_sa_transparence(): void
    {
        $this->envoyer($this->proprio, 'entreprise/logo', $this->png(100, 100, true))->assertOk();
        $logo = imagecreatefromstring($this->avec($this->proprio)->get('/api/v1/entreprise/logo')->getContent());
        $alpha = (imagecolorat($logo, 2, 2) >> 24) & 0x7F;
        $this->assertSame(127, $alpha, 'le coin est resté transparent');
    }

    public function test_seul_le_proprietaire_change_le_logo_et_le_chemin_n_est_pas_expose(): void
    {
        $this->envoyer($this->vendeur, 'entreprise/logo', $this->png())->assertForbidden();
        $this->envoyer($this->magasinier, 'entreprise/logo', $this->png())->assertForbidden();

        $this->envoyer($this->proprio, 'entreprise/logo', $this->png())->assertOk();
        $me = $this->avec($this->proprio)->getJson('/api/v1/auth/me')->assertOk()->getContent();
        $this->assertStringNotContainsString('entreprises\/', $me, 'aucun chemin de fichier interne dans les réponses');
        $this->assertArrayNotHasKey('logo', $this->avec($this->proprio)->getJson('/api/v1/auth/me')->json('entreprise'));
    }

    public function test_le_logo_figure_sur_la_facture_pdf(): void
    {
        $vente = fn () => $this->avec($this->proprio)->postJson('/api/v1/ventes', [
            'uuid' => (string) \Illuminate\Support\Str::uuid(),
            'lignes' => [['produit_id' => $this->riz->id, 'quantite' => 1]],
            'paiements' => [['mode' => 'especes', 'montant' => 13500]],
        ])->assertCreated()->json('data.id');

        $sans = $vente();
        $taillesSans = strlen($this->avec($this->proprio)->get("/api/v1/ventes/$sans/pdf")->getContent());

        $this->envoyer($this->proprio, 'entreprise/logo', $this->png(400, 400))->assertOk();
        $avec = $vente();
        $pdf = $this->avec($this->proprio)->get("/api/v1/ventes/$avec/pdf")->assertOk();
        $this->assertStringStartsWith('%PDF-', $pdf->getContent());
        $this->assertGreaterThan($taillesSans, strlen($pdf->getContent()), 'le PDF contient l\'image du logo');
    }
}
