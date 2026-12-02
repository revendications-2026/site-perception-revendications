# Revendications lycéennes 2026 — étude par comparaison de paires

**👉 Voir le site : https://bj9255.github.io/site-perception-revendications/**

Code du site de résultats de l'étude menée dans le cadre du cours de **perception du consommateur** (M2) :
quelles revendications du mouvement lycéen et étudiant de 2026 les répondants jugent-ils les plus urgentes ?

Le site présente :

| Page | Fichier | Contenu |
|---|---|---|
| Accueil | `index.qmd` | Contexte, protocole, chiffres clés |
| Répondants | `repondants.qmd` | Profil des répondants (covariables seules) |
| Classement | `classement.qmd` | Classement des revendications par urgence (score de choix, Bradley-Terry) |
| Selon le profil | `croisements.qmd` | Classement selon le statut, le milieu, le secteur, la bourse |
| Période et engagement | `periode.qmd` + `Analyse_mouvement_lyceen_2026.Rmd` + `Cinetique.Rmd` | Attentes, gestion, engagement par période |
| Réponses libres | `textes.qmd` | Thèmes de la question ouverte (sans publier les réponses) |
| Annexes | `passation.qmd`, `04_graphs_conso.Rmd`, `methode.qmd` | Passation, tableaux de synthèse, méthode |

## Mettre à jour le site

Onglet **Actions** → **Mettre à jour le site** → **Run workflow**.
Le workflow télécharge les réponses depuis MindProbe (JATOS), relance toutes les analyses et republie le site.

Réglages nécessaires une seule fois (Settings du dépôt) :

1. **Secrets and variables → Actions → New repository secret** : `JATOS_TOKEN` = jeton personnel MindProbe
   (dans MindProbe : votre nom en haut à droite → *My API tokens* → *New Token*).
2. **Pages → Source : GitHub Actions**.

## Travailler en local (RStudio)

Ouvrir `site-perception-revendications.Rproj`, puis dans le terminal :

```bash
export JATOS_TOKEN="jap_..."      # ou déposer un export manuel (.txt / .zip) dans donnees_brutes/
bash R/telecharger_jatos.sh
Rscript R/analyser_donnees.R      # écrit etude_perception.RData
quarto render                     # site dans _site/
```

## Données et confidentialité

Les réponses des participants (dossier `donnees_brutes/`, `etude_perception.RData`, `resultats/`) sont exclues du dépôt
par `.gitignore` et ne sont jamais publiées : le site ne montre que des résultats agrégés, et les réponses libres
ne sont présentées que sous forme de thèmes et de fréquences.
