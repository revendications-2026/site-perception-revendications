# Pages du site

Chaque fichier correspond à une page du site (l'accueil, lui, est `index.qmd` à la racine).

| Fichier | Page du site | Origine |
|---|---|---|
| `repondants.qmd` | Répondants | document de classe *Doc_mere* |
| `classement.qmd` | Classement › Score de choix | nouvelle page |
| `06_bradley_terry.Rmd` | Classement › Modèle de Bradley-Terry | document de classe |
| `croisements.qmd` | Selon le profil | *Doc_mere* + comparaison lycéens / étudiants |
| `periode.qmd` | Période et engagement | *Doc_mere* + `periode_morceaux/` |
| `textes.qmd` | Réponses libres | nouvelle page |
| `passation.qmd` | Annexes › Conditions de passation | *Doc_mere* |
| `04_graphs_conso.Rmd` | Annexes › Tableaux de synthèse | document de classe |
| `methode.qmd` | Annexes › Méthode et mise à jour | nouvelle page |

`periode_morceaux/` contient des fichiers **inclus** dans la page « Période » (ils ne forment pas une page à eux seuls) :
l'analyse par période, le graphique interactif (`Cinetique.Rmd`) et la frise chronologique.

Toutes les pages chargent `scripts/commun.R` au début : c'est là que sont préparées les variables communes.
Pour ajouter une page : créer le fichier ici, puis l'ajouter dans `_quarto.yml` (listes `render` et `navbar`).
