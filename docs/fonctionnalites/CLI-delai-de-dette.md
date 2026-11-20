# Délai d'échéance des dettes

**Statut** : implémenté · **Code** : `Parametre::delaiDette()`, `Dette::scopeEchues`, `NotificationService`, `ParametreController`

- Réglage **par entreprise** : `delai_dette_jours` (1 à 365, **30 par défaut**), modifiable dans Plus → Paramètres.
- Une dette est **échue** quand sa date d'échéance est passée : la date d'échéance de la dette si elle existe, sinon **date de la vente + délai**.
- Effets : statut « échue » sur la fiche client et la liste des clients, compteur `nombre_echues` du résumé des dettes, indicateur « dettes échues » du tableau de bord, `date_echeance` dans le détail d'une vente à crédit, et **notification** « dette échue » envoyée chaque matin (08:00, heure du Cameroun) par la tâche `afristock:dettes-echues`.
- Changer le délai **s'applique aussi aux dettes déjà créées** (l'échéance se recalcule à partir de la date de vente).

## Tests
API : `AmeliorationsTest` (`test_le_delai_de_dette_se_regle_dans_les_parametres`, `test_les_dettes_echues_suivent_le_delai_de_chaque_entreprise`).
