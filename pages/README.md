# Pages du site

Chaque fichier correspond à une page du site (l'accueil, lui, est `index.qmd` à la racine).
Le texte et les calculs viennent du document de classe *Doc_mere_complet.qmd*, découpé par partie.

| Fichier | Page du site | Partie de Doc_mere_complet |
|---|---|---|
| `repondants.qmd` | Répondants | 4. Les répondants : lecture des covariables |
| `classement.qmd` | Classement › Par ordre d'urgence | 6. Classement des revendications par ordre d'urgence |
| `06_bradley_terry.Rmd` | Classement › Modèle de Bradley-Terry : détail | document de classe séparé |
| `croisements.qmd` | Selon le profil | 7. Classement selon les covariables |
| `periode.qmd` | Période | 5. Évolution de la perception + annexes A, B, C |
| `textes.qmd` | Réponses libres | page ajoutée (question ouverte) |
| `conclusion.qmd` | Conclusion | 8. Conclusion |
| `04_graphs_conso.Rmd` | Annexes › Tableaux de synthèse | document de classe séparé |
| `methode.qmd` | Annexes › Méthode et mise à jour | page ajoutée |

`periode_morceaux/` contient la frise chronologique et le graphique interactif (`Cinetique.Rmd`), affichés dans la page « Période ».

Toutes les pages chargent `scripts/commun.R` au début ; les pages Classement, Selon le profil et Conclusion
chargent aussi `scripts/bradley_terry.R`. Pour ajouter une page : créer le fichier ici, puis l'ajouter dans
`_quarto.yml` (listes `render` et `navbar`).
