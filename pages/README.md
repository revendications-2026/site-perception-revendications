# Pages du site

Chaque fichier correspond à une page du site (l'accueil, lui, est `index.qmd` à la racine).
Le texte et les calculs viennent du document de classe *Doc_mere_complet.qmd*, découpé par partie.

| Fichier | Page du site | Partie de Doc_mere_complet |
|---|---|---|
| `filtrage.qmd` | Filtrage | partie d'Hodé et d'Alexandre |
| `repondants.qmd` | Répondants | 4. Les répondants : lecture des covariables |
| `modeles.qmd` | Modèles mathématiques | Bradley-Terry et Thurstone, présentation générale |
| `croisements.qmd` | Classement | 7. Classement selon les covariables |
| `periode.qmd` | Période | 5. Évolution de la perception |
| `analyse_textuelle.qmd` | Analyse textuelle | analyse textuelle d'Anatole (figée au 18/11/2026) |
| `conclusion.qmd` | Conclusion | 8. Conclusion |
| `annexes.qmd` | Annexes › Annexes A, B, C : période | annexes A, B, C |
| `06_bradley_terry.Rmd` | Annexes › Modèle de Bradley-Terry : détail | document de classe séparé |
| `04_graphs_conso.Rmd` | Annexes › Tableaux de synthèse | document de classe séparé |
| `methode.qmd` | Annexes › Méthode et mise à jour | page ajoutée |

`periode_morceaux/` contient la frise chronologique et le graphique interactif (`Cinetique.Rmd`), affichés dans la page « Période ».

Toutes les pages chargent `scripts/commun.R` au début ; les pages Classement et Conclusion
chargent aussi `scripts/bradley_terry.R` ; Période et Annexes chargent `scripts/periode_setup.R`. Pour ajouter une page : créer le fichier ici, puis l'ajouter dans
`_quarto.yml` (listes `render` et `navbar`).
