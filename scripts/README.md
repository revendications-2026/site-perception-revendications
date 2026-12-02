# Scripts

Ils s'exécutent dans l'ordre, depuis la racine du dépôt (c'est ce que fait le bouton « Mettre à jour le site ») :

1. `1_telecharger_jatos.sh` : télécharge toutes les réponses de l'étude 29874 sur MindProbe (jeton `JATOS_TOKEN`)
   et les dépose dans `donnees_brutes/`.
2. `2_analyser_donnees.R` : lit l'export, garde les participants complets (30 paires + page de fin), applique le
   filtre de légitimité (écarté si 6 revendications ou moins jugées légitimes) et écrit `etude_perception.RData`.

`commun.R` est chargé au début de chaque page : packages, couleurs, fonctions de tableaux, zone de résidence,
indice de milieu économique, profils de ménage, scores individuels des revendications.

`periode_setup.R` prépare la partie Période (chargé par les pages Période et Annexes).

`bradley_terry.R` est chargé par les pages Classement et Conclusion : modèle de Bradley-Terry
(algorithme MM, bootstrap par participant) et tests de permutation par covariable. Ces calculs sont gardés
dans `resultats/bradley_terry_cache.rds` pour n'être faits qu'une fois par mise à jour.
