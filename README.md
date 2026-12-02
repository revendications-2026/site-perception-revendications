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
| L'accueil (introduction, protocole, données et traitement) | `index.qmd` |
| Les répondants (statut, âge, cartes, milieu, bourse, passation, synthèse) | `pages/repondants.qmd` |
| Le modèle mathématique : classement global (Bradley-Terry, bootstrap) | `pages/classement.qmd` |
| Le détail du modèle de Bradley-Terry | `pages/06_bradley_terry.Rmd` |
| Le classement selon le profil (onglet « Classement » : tests, graphique interactif) | `pages/croisements.qmd` |
| La période et l'engagement (+ annexes A, B, C) | `pages/periode.qmd` |
| La frise et le graphique interactif de la période | `pages/periode_morceaux/Cinetique.Rmd`, `frise_macron_gouvernement.html` |
| Les réponses libres (thèmes, mots-clés) | `pages/textes.qmd` |
| L'analyse textuelle (AFC, six thèmes, citations) — analyse **figée**, voir plus bas | `pages/analyse_textuelle.qmd` |
| La conclusion | `pages/conclusion.qmd` |
| Les tableaux de synthèse | `pages/04_graphs_conso.Rmd` |
| La page « Méthode et mise à jour » | `pages/methode.qmd` |
| Le menu du haut, l'ordre des pages | `_quarto.yml` |
| Les couleurs, polices, marges | `ressources/styles.scss` |
| Les références bibliographiques | `ressources/senso_biblio.bib` |
| La lecture des données (filtre, participants complets) | `scripts/2_analyser_donnees.R` |
| Les variables partagées par toutes les pages (milieu, profils, scores) | `scripts/commun.R` |
| Le calcul du modèle de Bradley-Terry et des tests par groupe | `scripts/bradley_terry.R` |

Le texte et les calculs viennent du document de classe **Doc_mere_complet.qmd**, découpé en pages.

**Modifier directement sur GitHub :** ouvrir le fichier → crayon ✏️ en haut à droite → modifier → **Commit changes**.
Puis lancer la mise à jour (ci-dessous) pour voir le changement sur le site.

Conseils :
- dans les pages, les blocs entre ` ```{r} ` et ` ``` ` calculent les chiffres et les graphiques : ne modifier que le texte autour, sauf si vous savez ce que vous faites ;
- les chiffres écrits sous la forme `` `r n_rep` `` se recalculent tout seuls ; les phrases d'interprétation, elles, sont à relire si les résultats changent ;
- une personne par page à la fois, pour éviter les modifications en conflit.

## Mettre à jour le site (bouton GitHub, aucun logiciel à installer)

Le site ne change pas tout seul : il faut lancer la mise à jour à la main. Elle **télécharge les dernières
réponses MindProbe**, **refait tous les calculs** et **republie le site**. À lancer après de nouvelles réponses,
ou après avoir modifié un fichier du dépôt.

**Lien direct :** https://github.com/revendications-2026/site-perception-revendications/actions/workflows/mise-a-jour.yml

Pas à pas :

1. En haut de cette page GitHub, cliquer sur l'onglet **Actions** (icône ▶ entre « Agents » et « Projects »).
2. Dans la colonne de gauche, cliquer sur **Mettre à jour le site**.
3. À droite, au-dessus de la liste, cliquer sur le bouton gris **Run workflow ▾**.
4. Dans le petit menu (Branch : `main`, ne rien changer), cliquer sur le bouton vert **Run workflow**.
5. Une ligne apparaît en haut de la liste avec un rond jaune 🟡 : la mise à jour tourne (5 à 6 minutes).
6. Quand le rond devient une coche verte ✅, le site est à jour. Ouvrir le site et recharger la page avec
   **Cmd + Maj + R** (Mac) ou **Ctrl + Maj + R** (Windows) pour ne pas voir l'ancienne version gardée en mémoire.

Seuls les membres du dépôt (collaborateurs) voient le bouton **Run workflow**.

### En cas de croix rouge ❌

L'ancien site reste en ligne, rien n'est cassé. Cliquer sur la ligne rouge, puis sur **construire** : l'étape
en rouge indique le problème.

| Étape en rouge | Cause probable | Que faire |
|---|---|---|
| Télécharger les réponses depuis JATOS | Jeton MindProbe expiré ou supprimé | Créer un nouveau jeton dans MindProbe (nom en haut à droite → *My API tokens* → *New Token*), puis le coller dans *Settings → Secrets and variables → Actions → JATOS_TOKEN* (crayon ✏️) |
| Lire et nettoyer les données | Format des réponses inattendu | Prévenir la personne qui gère `scripts/2_analyser_donnees.R` |
| Construire le site | Erreur dans une page modifiée | Le message indique le fichier et la ligne (ex. `Quitting from pages/classement.qmd:42`) : corriger ou annuler la dernière modification |

### Ce que fait la mise à jour, dans l'ordre

1. télécharge toutes les réponses de l'étude MindProbe 29874 (`scripts/1_telecharger_jatos.sh`) ;
2. les nettoie et garde les questionnaires complets (`scripts/2_analyser_donnees.R`) ;
3. construit toutes les pages du site avec Quarto ;
4. vérifie qu'aucune donnée individuelle ne part en ligne ;
5. publie le site sur GitHub Pages.

Les réponses téléchargées sont effacées à la fin : elles ne sont jamais enregistrées dans le dépôt.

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
et ne sont jamais publiées : le site ne montre que des résultats agrégés. Les réponses libres sont présentées
sous forme de thèmes et de fréquences ; seule la page « Analyse textuelle » cite quelques réponses typiques
(environ 3 par thème), relues pour vérifier qu'elles ne contiennent ni nom ni établissement.

## L'analyse textuelle est figée

Les six thèmes de `pages/analyse_textuelle.qmd` ont été nommés et commentés à la main. Si on refaisait la
classification à chaque mise à jour, de nouvelles réponses changeraient les numéros et le contenu des classes,
et le texte deviendrait faux. Cette page porte donc toujours sur les mêmes réponses : celles reçues jusqu'au
18/11/2026, c'est-à-dire jusqu'au résultat JATOS n° 1321452 (`seuil_resultat`, en haut de la page). Le
bouton « Mettre à jour le site » la reconstruit à l'identique ; les autres pages, elles, intègrent les
nouvelles réponses.

Pour l'étendre à de nouvelles réponses : changer `seuil_resultat` et `date_seuil`, construire le site, puis
**relire** les mots caractéristiques et les citations de chaque classe, et corriger `noms_themes` ainsi que
tous les paragraphes d'interprétation (y compris le sens des axes de la carte des mots). Relire aussi les
nouvelles citations avant de publier.

Le numéro de résultat (`numero_resultat`) est lu par `scripts/2_analyser_donnees.R` dans le nom des dossiers
de l'export JATOS (`study_result_...`). Il croît avec la date de passation.
