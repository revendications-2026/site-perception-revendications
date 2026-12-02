# Revendications lycéennes 2026 — étude par comparaison de paires

**👉 Voir le site : https://revendications-2026.github.io/site-perception-revendications/**

Compte rendu du cours de **perception du consommateur** (M2) : quelles revendications du mouvement lycéen
et étudiant de 2026 les répondants jugent-ils les plus urgentes ? Le site est calculé à partir des réponses
MindProbe (JATOS) et se met à jour d'un clic.

## Organisation du dépôt

```
├── index.qmd                 page d'accueil du site
├── pages/                    toutes les autres pages du site (une page = un fichier)
│   └── periode_morceaux/     analyse par période + frise, inclus dans la page « Période »
├── scripts/                  code R : téléchargement et nettoyage des données, préparation commune
├── ressources/               cartes, bibliographie, style des citations, mise en forme du site
├── donnees_brutes/           réponses des participants (vide sur GitHub : jamais publiées)
├── _quarto.yml               réglages du site : liste des pages, menu du haut
└── .github/workflows/        le bouton « Mettre à jour le site »
```

## Je veux modifier…

| Ce que je veux changer | Fichier |
|---|---|
| L'accueil (contexte, protocole, chiffres clés) | `index.qmd` |
| Le profil des répondants (statut, âge, cartes, milieu, ACM) | `pages/repondants.qmd` |
| Le classement des revendications | `pages/classement.qmd` |
| Le modèle de Bradley-Terry | `pages/06_bradley_terry.Rmd` |
| Les revendications selon le profil (statut, milieu, bourse…) | `pages/croisements.qmd` |
| Les notes par période | `pages/periode.qmd` |
| L'analyse détaillée par période et la frise | `pages/periode_morceaux/Analyse_mouvement_lyceen_2026.Rmd`, `Cinetique.Rmd` |
| Les réponses libres (thèmes, mots-clés) | `pages/textes.qmd` |
| Les conditions de passation | `pages/passation.qmd` |
| Les tableaux de synthèse | `pages/04_graphs_conso.Rmd` |
| La page « Méthode et mise à jour » | `pages/methode.qmd` |
| Le menu du haut, l'ordre des pages | `_quarto.yml` |
| Les couleurs, polices, marges | `ressources/styles.scss` |
| Les références bibliographiques | `ressources/senso_biblio.bib` |
| La lecture des données (filtre, participants complets) | `scripts/2_analyser_donnees.R` |
| Les variables partagées par toutes les pages (milieu, profils, scores) | `scripts/commun.R` |

**Modifier directement sur GitHub :** ouvrir le fichier → crayon ✏️ en haut à droite → modifier → **Commit changes**.
Puis lancer la mise à jour (ci-dessous) pour voir le changement sur le site.

Conseils :
- dans les pages, les blocs entre ` ```{r} ` et ` ``` ` calculent les chiffres et les graphiques : ne modifier que le texte autour, sauf si vous savez ce que vous faites ;
- les chiffres écrits sous la forme `` `r n_rep` `` se recalculent tout seuls ; les phrases d'interprétation, elles, sont à relire si les résultats changent ;
- une personne par page à la fois, pour éviter les modifications en conflit.

## Mettre à jour le site

Onglet **Actions** → **Mettre à jour le site** → **Run workflow** → **Run workflow** (vert).
Compter 5 à 6 minutes : coche verte = site à jour ; croix rouge = erreur (l'ancien site reste en ligne, cliquer
sur la ligne pour voir l'étape qui a échoué).

Le workflow télécharge les réponses depuis MindProbe, lance `scripts/2_analyser_donnees.R`, construit le site
et le publie sur GitHub Pages. Le jeton MindProbe est rangé dans *Settings → Secrets and variables → Actions*
(`JATOS_TOKEN`).

## Travailler sur son ordinateur (RStudio)

Ouvrir `site-perception-revendications.Rproj`, puis dans le terminal de RStudio :

```bash
export JATOS_TOKEN="jap_..."            # jeton MindProbe personnel (ou déposer un export dans donnees_brutes/)
bash scripts/1_telecharger_jatos.sh
Rscript scripts/2_analyser_donnees.R    # écrit etude_perception.RData
quarto render                           # site dans _site/ (ouvrir _site/index.html)
```

Penser à récupérer les modifications des autres avant de commencer (`git pull`).

## Données et confidentialité

Les réponses des participants (`donnees_brutes/`, `etude_perception.RData`, `resultats/`) sont exclues du dépôt
et ne sont jamais publiées : le site ne montre que des résultats agrégés, et les réponses libres ne sont
présentées que sous forme de thèmes et de fréquences.
