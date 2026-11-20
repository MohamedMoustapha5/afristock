# Test manuel — améliorations après le Sprint 6

À faire dans Chrome, API lancée (`cd afristock-api ; .\serve.ps1`) et application (`cd afristock ; flutter run -d chrome`). Comptes : voir [DEMARRAGE.md](../DEMARRAGE.md).

## 1. Nouvelle interface (maquette)
- [ ] Connexion : logo, champs, lien « Créer un compte » ; inscription avec type d'activité et case des conditions
- [ ] Accueil, Ventes, Stock, Clients, Plus : barre du bas dans cet ordre
- [ ] Console `/admin` : Vue d'ensemble, Entreprises (onglets), Plans et abonnements, Statistiques d'usage

## 2. Photos et logo (→ [MED-photos-et-logo](../fonctionnalites/MED-photos-et-logo.md))
- [ ] Propriétaire : ajouter une photo à un produit, elle apparaît dans la liste, la caisse et la fiche ; la remplacer ; la supprimer
- [ ] Plus → Paramètres : ajouter le logo ; il apparaît sur la carte de l'entreprise et sur la **facture PDF**
- [ ] Un fichier qui n'est pas une image, ou de plus de 4 Mo, est refusé avec un message clair
- [ ] Le vendeur voit le logo mais ne peut pas le changer

## 3. Remise et paiement en plusieurs modes (→ [VEN-remise-et-paiement-mixte](../fonctionnalites/VEN-remise-et-paiement-mixte.md))
- [ ] Remise sur **une ligne** du panier, puis remise globale : le total est juste, la facture les affiche
- [ ] Encaisser 5 000 en espèces + une partie en Mobile Money (référence) + le reste à crédit (client obligatoire)
- [ ] Une remise plus grande que le montant est refusée

## 4. Délai de dette (→ [CLI-delai-de-dette](../fonctionnalites/CLI-delai-de-dette.md))
- [ ] Plus → Paramètres : passer le délai à 1 jour ; une dette de plus d'un jour devient « échue » (fiche client, accueil)
- [ ] Remettre 30 jours : elle ne l'est plus

## 5. Rapports Marges et Caisse (→ [RAP-05-06](../fonctionnalites/RAP-05-06-marges-et-cloture.md))
- [ ] Rapports → Marges : chiffre d'affaires, coût, marge et taux par produit ; la somme des chiffres d'affaires = le chiffre d'affaires du rapport des ventes
- [ ] Plus → Clôture de caisse : le vendeur ne voit que ses encaissements ; le propriétaire voit tout, par mode et par vendeur
- [ ] Export PDF et Excel de chacun

## 6. Journal d'activité (→ [JOU-journal-activite](../fonctionnalites/JOU-journal-activite.md))
- [ ] Propriétaire : Plus → Journal d'activité ; faire une vente puis l'annuler (avec motif) : les deux lignes apparaissent en tête avec le bon auteur
- [ ] « Voir plus » charge les lignes plus anciennes
- [ ] Le vendeur, le magasinier et le comptable **n'ont pas** cette entrée

## 7. Double authentification de la console
- [ ] `/admin` → profil de l'administrateur : activer l'application d'authentification (QR code), noter les codes de secours
- [ ] Se déconnecter puis se reconnecter : le code à 6 chiffres est demandé
- [ ] Un code de secours fonctionne une fois
