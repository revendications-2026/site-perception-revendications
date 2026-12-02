# ============================================================================
# ANALYSER_DONNEES.R : un seul script pour lire ET résumer un export JATOS
# ----------------------------------------------------------------------------
# MODE D'EMPLOI
#   1. Exporter depuis JATOS / MindProbe :
#        étude > Results > bouton "All" > Export Results > Data only > Plain text
#   2. Déposer le fichier (.txt ou .zip) dans le dossier "donnees_brutes" qui est
#      à côté de ce script. S'il y en a plusieurs, le PLUS RÉCENT est lu.
#      (Sans dossier "donnees_brutes", une fenêtre vous demande le fichier.)
#   3. Ouvrir le projet (fichier .Rproj) dans RStudio, puis lancer ce script avec "Source"
#      (ou, dans un terminal, depuis le dossier du projet : Rscript scripts/2_analyser_donnees.R).
#   Sur GitHub, le bouton « Run workflow » fait tout cela automatiquement.
#   Rien n'est conservé d'un lancement à l'autre : le dossier "resultats" est
#   vidé puis reconstruit à chaque fois, avec le fichier le plus récent seulement.
#
# FORMATS RECONNUS (automatiquement) : toute étude de comparaison par paires du type
#   « revendications » (champs tache / item_gauche / choix : v4, v10, v10_2, ...)
#   et l'ancienne étude « etude_paires » (champs task / paire / profil).
#   Les pages de questions (profil) sont détectées toutes seules, quel que soit
#   leur contenu : choix unique, choix multiples (« a | b » -> colonnes 0/1), texte.
#
# OPTIONS (modifiables ci-dessous) : fichier précis, libellés des revendications.
#
# SEULS LES PARTICIPANTS COMPLETS (toutes les paires + la page de fin) SONT GARDÉS.
#
# IDENTIFIANTS : « participant » = numéro de résultat JATOS s'il est enregistré, sinon
#   le code aléatoire du questionnaire. La colonne duree_totale_s (somme des temps de
#   réponse) permet de retrouver la personne dans le tableau web de MindProbe (colonne
#   « Duration »). Si worker_id est rempli, c'est le « Worker ID » de ce tableau.
#
# RÈGLE POUR LES RÉPONSES MODIFIÉES (retour en arrière) : choix = le DERNIER,
#   temps de réponse = celui de la PREMIÈRE réponse, n_revisions = nombre de changements.
#
# TABLEAUX (dossier « resultats ») : 5 fichiers, tous reliés par la clé « juge »
#   juge_produit.csv   JUGE x PRODUIT : 1 ligne par juge et par revendication
#                      (nb de fois choisie, nb de fois vue, score = choisie / vue)
#   juge_profil.csv    JUGE x PROFIL  : 1 ligne par juge (covariables, appareil, qualité des réponses)
#   legitimite.csv     JUGE x LÉGITIMITÉ : cases « légitime » cochées au début (L01..L10 = 1/0), pour TOUS ceux
#                      qui ont validé la page de lecture, y compris les écartés (≤ 6 cases) qui n'ont pas fait les paires
#   juge_fusionne.csv  les deux ensemble : 1 ligne par juge, colonnes R01..Rnn + profil
#   base_complete.csv  1 ligne par choix (essai) : côté, temps de réponse, + profil du juge
#   (classement et participants s'affichent dans la console et existent dans R)
#   Chaque tableau est aussi sauvegardé en .rds (classement et participants inclus).
#   analyse.RData regroupe ces objets pour les recharger avec load().
#   etude_perception.RData (à la racine du projet) : fichier lu par toutes les pages du site.
#   juge_profil et juge_fusionne y contiennent aussi les participants qui ont validé la page
#   de lecture sans finir (écartés par le filtre ou abandons) : complet = FALSE, R01..R10 vides.
# ============================================================================

# ---- OPTIONS -----------------------------------------------------------------
fichier <- NULL     # ex. "/chemin/vers/jatos_results_data_....txt" ; NULL = le plus récent du dossier

# Libellés des revendications, dans l'ordre (R01 = 1ère). Sans effet sur les calculs.
libelles <- c(
  "Rénover les établissements scolaires et universitaires",
  "Embaucher massivement du personnel scolaire",
  "Repenser les rythmes scolaires et universitaires",
  "Élargir l'accès aux études supérieures",
  "Renforcer la présence des représentants étudiants",
  "Revaloriser les bourses et rétablir les APL pour tous",
  "Appliquer le repas à 1 € pour tous",
  "Homogénéiser les frais entre tous les étudiants",
  "Améliorer l'accès aux logements étudiants",
  "Interdire les violences policières à l'encontre des étudiants"
)
# ------------------------------------------------------------------------------

# --- 0. Préparation ------------------------------------------------------------
if (getRversion() < "4.1.0")
  stop("Ce script demande R 4.1 ou plus récent (votre version : ", as.character(getRversion()), ").")
for (pkg in c("jsonlite", "dplyr", "tidyr", "purrr")) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    message("Installation du package « ", pkg, " » (une seule fois)...")
    install.packages(pkg, repos = "https://cloud.r-project.org")
  }
}
suppressPackageStartupMessages({ library(jsonlite); library(dplyr); library(tidyr); library(purrr) })
`%||%` <- function(a, b) if (is.null(a)) b else a

# Dossier du projet : le script est lancé depuis la racine du projet (projet RStudio,
# ou « Rscript scripts/2_analyser_donnees.R » dans un terminal ou sur GitHub).
dossier_script <- getwd()
if (basename(dossier_script) == "scripts")
  dossier_script <- dirname(dossier_script)   # lancé depuis le dossier scripts/
dossier_brut   <- file.path(dossier_script, "donnees_brutes")
dossier_sortie <- file.path(dossier_script, "resultats")

# --- 1. Choisir LE fichier à lire ----------------------------------------------
tmp <- file.path(tempdir(), "jatos_unzip"); unlink(tmp, recursive = TRUE); dir.create(tmp, showWarnings = FALSE)

if (is.null(fichier)) {
  candidats <- if (dir.exists(dossier_brut))
    list.files(dossier_brut, pattern = "\\.(txt|json|jsonl|zip)$", full.names = TRUE) else character()
  if (length(candidats) > 0) {
    fichier <- candidats[order(file.mtime(candidats), basename(candidats))][length(candidats)]   # le plus récent
    if (length(candidats) > 1)
      message(length(candidats), " fichiers dans donnees_brutes : seul le plus récent est lu (les autres sont ignorés).")
  } else {
    if (!interactive()) stop("Aucun fichier dans ", dossier_brut, " : déposez-y l'export JATOS (.txt ou .zip).")
    message("Choisissez votre fichier d'export dans la fenêtre qui s'ouvre (jatos_results_data_....txt ou .zip).")
    fichier <- file.choose()
  }
}
fichier <- path.expand(fichier)
if (!file.exists(fichier)) stop("Fichier introuvable : ", fichier)
if (grepl("\\.zip$", fichier, ignore.case = TRUE)) {
  unzip(fichier, exdir = tmp)
  fichiers <- list.files(tmp, pattern = "\\.(txt|json|jsonl)$", full.names = TRUE, recursive = TRUE)
} else fichiers <- fichier
if (length(fichiers) == 0) stop("Aucun fichier de données dans : ", fichier)

# --- 2. Lire et reconnaître le format ---------------------------------------------
lire_objets <- function(f) {
  x <- readLines(f, warn = FALSE, encoding = "UTF-8")
  x <- x[nzchar(trimws(x))]
  x <- unlist(strsplit(gsub("\\}\\s*\\{", "}\n{", x), "\n"))
  out <- list()
  for (l in x) {
    o <- tryCatch(fromJSON(l, simplifyVector = FALSE), error = function(e) NULL)
    if (is.null(o)) next
    if (is.null(names(o))) out <- c(out, o) else out <- c(out, list(o))
  }
  out <- Filter(function(o) !is.null(o$task) || !is.null(o$tache), out)
  # Numéro du résultat JATOS, lu dans le chemin de l'export (« study_result_1311604/... »).
  # Il croît avec la date de passation : il sert à figer l'analyse textuelle (pages/analyse_textuelle.qmd).
  num <- regmatches(f, regexpr("(?<=study_result_)[0-9]+", f, perl = TRUE))
  if (length(num) == 1) out <- lapply(out, function(o) { o$numero_resultat <- as.integer(num); o })
  out
}
objs <- unique(unlist(lapply(fichiers, lire_objets), recursive = FALSE))
format <- "inconnu"
if (any(vapply(objs, function(o) identical(o$task,  "paire"), logical(1)))) format <- "v1"
if (any(vapply(objs, function(o) identical(o$tache, "paire"), logical(1)))) format <- "v4"
cat("Fichier lu :", basename(fichier), "\n")
cat(length(objs), "lignes de données ; format :", format, "\n")
if (format == "inconnu")
  stop("Aucune réponse aux paires reconnue dans ce fichier.\n",
       "Vérifiez qu'il s'agit de l'export « Data only » de l'étude, avec toutes les lignes cochées (bouton « All »).")

# --- 3. Outils ---------------------------------------------------------------------
plat <- function(o) {                       # une ligne -> tibble (valeurs simples uniquement)
  o <- o[!vapply(o, function(v) is.list(v) || length(v) != 1, logical(1))]
  as_tibble(o)
}
eclater_texte <- function(df, col, sep = " \\| ") {   # « a | b » -> colonnes 0/1
  morceaux <- strsplit(ifelse(is.na(df[[col]]), "", df[[col]]), sep)
  for (m in sort(setdiff(unique(unlist(morceaux)), "")))
    df[[paste0(col, "__", m)]] <- map_int(morceaux, ~ as.integer(m %in% .x))
  df
}

# --- 4a. Ancienne étude « etude_paires » (task / paire / profil) -------------------
traiter_v1 <- function(objs) {
  essais <- objs |> keep(~ identical(.x$task, "paire")) |> map_dfr(plat) |>
    transmute(participant = as.character(study_result_id), essai, essai_plan, gauche_id, droite_id, paire,
              orientation_inversee, choisi_id, rejete_id, choisi_cote, rt_ms = rt, onglet_quitte, disposition)
  profils <- map_dfr(objs |> keep(~ identical(.x$task, "profil")), function(o) {
    champs <- map(o$response, function(v) {
      if (is.null(v)) NA_character_ else if (is.list(v) || length(v) > 1) list(unlist(v)) else as.character(v)
    })
    tibble(participant = as.character(o$study_result_id %||% NA), !!!champs)
  })
  for (nom in names(profils)[map_lgl(profils, is.list)]) {
    for (m in sort(unique(unlist(profils[[nom]]))))
      profils[[paste0(nom, "__", m)]] <- map_int(profils[[nom]], ~ as.integer(m %in% .x))
    profils[[nom]] <- map_chr(profils[[nom]], ~ paste(.x, collapse = ";"))
  }
  par_tache <- function(tache, vide, ...) {
    x <- objs |> keep(~ identical(.x$task, tache)) |> map_dfr(plat)
    if (nrow(x) == 0) return(vide)
    transmute(x, participant = as.character(study_result_id), ...)
  }
  fin      <- par_tache("fin", tibble(participant = character(), a_fin = logical()), a_fin = TRUE)
  appareil <- par_tache("appareil",
                        tibble(participant = character(), worker_id = character(), largeur = numeric(),
                               hauteur = numeric(), mobile = logical(), ecran_tactile = logical(), user_agent = character()),
                        worker_id = as.character(worker_id), largeur, hauteur, mobile, ecran_tactile, user_agent)
  lecture  <- par_tache("lecture", tibble(participant = character(), temps_lecture_ms = numeric()), temps_lecture_ms = rt)
  list(etiquette = paste0("etude_paires_v", (objs[[1]]$version_etude %||% "1")), n_paires = 30L,
       essais = essais, profils = profils,
       extra = fin |> full_join(appareil, by = "participant") |> full_join(lecture, by = "participant"))
}

# --- 4b. Étude « revendications » (tache / item_gauche / choix) : v4, v10, v10_2, ... ---
traiter_v4 <- function(objs) {
  lignes <- map(objs, plat)
  # Un même champ de questionnaire peut être un nombre dans une version de
  # l'étude et du texte dans une autre. Conserver ces réponses sans perte en
  # harmonisant uniquement les colonnes qui mélangent texte et autres types.
  types <- list()
  for (ligne in lignes) {
    for (nom in names(ligne))
      types[[nom]] <- union(types[[nom]], typeof(ligne[[nom]]))
  }
  champs_mixtes <- names(types)[vapply(types, function(x)
    "character" %in% x && length(x) > 1L, logical(1))]
  if (length(champs_mixtes) > 0) {
    message("Champs harmonisés en texte : ", paste(champs_mixtes, collapse = ", "))
    lignes <- map(lignes, function(ligne) {
      for (nom in intersect(names(ligne), champs_mixtes))
        ligne[[nom]] <- as.character(ligne[[nom]])
      ligne
    })
  }
  d <- bind_rows(lignes)
  # certaines versions n'enregistrent pas les numéros JATOS : on utilise alors le code aléatoire
  if (!"jatos_resultat" %in% names(d)) d$jatos_resultat <- NA_character_
  if (!"jatos_worker"   %in% names(d)) d$jatos_worker   <- NA_character_
  if (!"version"        %in% names(d)) d$version        <- NA_character_
  if (!"numero_resultat" %in% names(d)) d$numero_resultat <- NA_integer_
  d <- d |> rename(code_participant = participant) |>
    mutate(participant = dplyr::coalesce(as.character(jatos_resultat), as.character(code_participant)),
           .ordre = row_number())
  essais <- d |> filter(tache == "paire", !is.na(choix)) |> arrange(participant, .ordre) |>
    group_by(participant, num_paire) |>
    summarise(gauche_id = last(item_gauche), droite_id = last(item_droite), paire = last(paire),
              choisi_id = last(choix), rejete_id = last(rejete), choisi_cote = last(cote_choisi),
              choix_initial = first(choix), rt_ms = first(temps_reponse_ms),
              rt_derniere_ms = last(temps_reponse_ms), n_revisions = n() - 1L, .groups = "drop") |>
    rename(essai = num_paire) |> arrange(participant, essai)

  # profil : toutes les pages de questions, dernière version validée de chaque page
  taches_structure <- c("consentement", "lecture", "consigne_paires", "paire", "fin", "appareil")
  colonnes_techniques <- c("code_participant", "participant", "jatos_worker", "jatos_resultat", "version",
    "numero_resultat", "n_paires", "mode_paires", "ecran_largeur", "mobile", "tache", "etape", "passage", "action",
    "temps_reponse_ms", "temps_total_ms", "response", "trial_type", "trial_index", "plugin_version",
    "time_elapsed", ".ordre", "consentement")
  quest <- d |> filter(!tache %in% taches_structure, action == "suivant") |>
    arrange(participant, .ordre) |> group_by(participant, tache) |> slice_tail(n = 1) |> ungroup()
  champs <- setdiff(names(quest), c(colonnes_techniques, "tache"))
  champs <- champs[vapply(champs, function(c) any(!is.na(quest[[c]]) & as.character(quest[[c]]) != ""), logical(1))]
  if (nrow(quest) > 0 && length(champs) > 0) {
    profils <- quest |> select(participant, all_of(champs)) |>
      mutate(across(where(is.character), ~ dplyr::na_if(.x, ""))) |>
      group_by(participant) |> summarise(across(everything(), ~ .x[!is.na(.x)][1]), .groups = "drop")
  } else profils <- tibble(participant = unique(d$participant))
  texte_libre <- c("commentaire", "probleme_urgent", "revendication_manquante", "ressenti_libre",
                   "avis_positif", "avis_negatif", "avis_commentaire")
  for (col in setdiff(names(profils), c("participant", texte_libre)))
    if (is.character(profils[[col]]) && any(grepl(" | ", profils[[col]], fixed = TRUE), na.rm = TRUE) &&
        max(nchar(profils[[col]]), na.rm = TRUE) < 1000) profils <- eclater_texte(profils, col)

  # terminé : page « fin » ou dernière page validée, selon la version de l'étude
  # (« avis » ou « question_texte », étape 40 dans l'export revendications_v10).
  fin <- d |> filter(tache == "fin" | (tache %in% c("avis", "question_texte") & action == "suivant")) |>
    distinct(participant) |> mutate(a_fin = TRUE)
  appareil <- d |> group_by(participant) |>
    summarise(version = first(na.omit(version)), numero_resultat = first(na.omit(numero_resultat)),
              worker_id = as.character(first(jatos_worker)),
              mobile = first(mobile), largeur = first(ecran_largeur),
              duree_totale_s = round(sum(temps_reponse_ms, na.rm = TRUE) / 1000),
              n_retours = sum(action == "retour", na.rm = TRUE), .groups = "drop")
  lecture <- d |> filter(tache == "lecture") |> group_by(participant) |>
    summarise(temps_lecture_ms = first(temps_reponse_ms), .groups = "drop")
  np <- suppressWarnings(max(as.numeric(d$n_paires), na.rm = TRUE)); if (!is.finite(np)) np <- 30
  # filtre de légitimité (page de lecture) : TOUS les participants qui l'ont validée, même écartés (< seuil)
  legit <- NULL
  if (all(c("legitimes", "n_legitimes") %in% names(d))) {
    legit <- d |> filter(tache == "lecture", action == "suivant", !is.na(n_legitimes)) |>
      arrange(participant, .ordre) |> group_by(participant) |> slice_tail(n = 1) |> ungroup() |>
      transmute(participant, legitimes = ifelse(is.na(legitimes), "", as.character(legitimes)),
                n_legitimes = as.integer(n_legitimes),
                ecarte = if ("ecarte" %in% names(d)) as.logical(ecarte) else NA)
  }
  list(etiquette = paste(na.omit(unique(d$version)), collapse = " + "), n_paires = as.integer(np),
       essais = essais, profils = profils, legit = legit,
       extra = appareil |> full_join(fin, by = "participant") |> full_join(lecture, by = "participant"))
}

# --- 5. Construire les tableaux --------------------------------------------------------
res <- if (format == "v1") traiter_v1(objs) else traiter_v4(objs)
n_paires <- res$n_paires

essais <- res$essais |>
  mutate(choisi_id = as.integer(choisi_id), rejete_id = as.integer(rejete_id),
         rt_tres_court = rt_ms < 300, rt_tres_long = rt_ms > 30000) |>
  arrange(participant, essai)
n_items <- max(c(essais$choisi_id, essais$rejete_id), na.rm = TRUE)
produits <- tibble(produit = seq_len(n_items), code = sprintf("R%02d", seq_len(n_items)),
                   libelle = ifelse(seq_len(n_items) <= length(libelles), libelles[seq_len(n_items)],
                                    paste("Revendication", seq_len(n_items))))
if (n_items != length(libelles))
  message("Attention : ", n_items, " revendications dans les données, ", length(libelles),
          " libellés dans le script (ligne « libelles » en haut) : à ajuster.")

participants <- essais |> group_by(participant) |>
  summarise(n_essais = n(), rt_median_ms = median(rt_ms), n_rt_tres_court = sum(rt_tres_court),
            n_rt_tres_long = sum(rt_tres_long), part_choix_droite = round(mean(choisi_cote == "droite"), 3),
            n_reponses_modifiees = if ("n_revisions" %in% names(essais)) sum(n_revisions > 0) else NA_integer_,
            n_onglet_quitte = if ("onglet_quitte" %in% names(essais)) sum(onglet_quitte) else NA_integer_,
            .groups = "drop") |>
  full_join(res$extra, by = "participant") |>
  mutate(n_essais = coalesce(n_essais, 0L), complet = coalesce(a_fin, FALSE) & n_essais == n_paires) |>
  select(-a_fin) |> select(where(~ !all(is.na(.x))))
participants$a_verifier <- with(participants,
  ifelse(complet & (part_choix_droite >= 0.9 | part_choix_droite <= 0.1 | rt_median_ms < 300), "OUI", ""))

cat("\nParticipants :", nrow(participants), "dont complets :", sum(participants$complet), "\n")
cat("Identifiants :", paste(head(participants$participant, 4), collapse = ", "),
    if (nrow(participants) > 4) "..." else "", "\n")
# Légitimité perçue des revendications : 1 ligne par participant ayant validé la page de lecture (écartés inclus)
legitimite <- NULL
if (!is.null(res$legit) && nrow(res$legit) > 0) {
  coches <- strsplit(res$legit$legitimes, "-", fixed = TRUE)
  legitimite <- res$legit |> rename(juge = participant) |> mutate(
    complet = juge %in% participants$participant[participants$complet],
    ecarte = coalesce(ecarte, n_legitimes <= 6L))
  for (k in seq_len(length(libelles)))
    legitimite[[sprintf("L%02d", k)]] <- as.integer(vapply(coches, function(z) as.character(k) %in% z, logical(1)))
  legitimite <- select(legitimite, juge, ecarte, complet, n_legitimes, starts_with("L"), -legitimes)
  cat("Filtre de légitimité :", nrow(legitimite), "participants, dont", sum(legitimite$ecarte),
      "écartés (6 revendications légitimes ou moins).\n")
}
if (!any(participants$complet))
  stop("Aucun participant complet (il faut ", n_paires, " paires et la page de fin).\n",
       "Vérifiez que l'export contient toutes les lignes (bouton « All ») et que des participants ont terminé.")
exclus <- participants$participant[!participants$complet]
if (length(exclus) > 0)
  cat(length(exclus), "incomplet(s) exclu(s) :", paste(exclus, collapse = ", "), "\n")

juges <- participants$participant[participants$complet]
participants_tous <- participants     # y compris incomplets (pour le fichier du site)
participants <- filter(participants, complet)
essais       <- filter(essais, participant %in% juges)
profils      <- filter(res$profils, participant %in% juges)
qualite <- c("version", "numero_resultat", "worker_id", "duree_totale_s", "complet", "mobile", "largeur", "hauteur", "temps_lecture_ms",
             "rt_median_ms", "n_rt_tres_court", "n_onglet_quitte", "part_choix_droite", "n_retours",
             "n_reponses_modifiees", "a_verifier")

classement <- essais |> pivot_longer(c(choisi_id, rejete_id), names_to = "role", values_to = "produit") |>
  group_by(produit) |> summarise(n_choisie = sum(role == "choisi_id"), n_vue = n(),
                                 part_choisie = round(n_choisie / n_vue, 3), .groups = "drop") |>
  left_join(produits, by = "produit") |> arrange(desc(part_choisie)) |>
  select(code, libelle, n_choisie, n_vue, part_choisie)

base_complete <- essais |>
  left_join(select(participants, participant, any_of(c("version", "worker_id", "complet", "mobile", "largeur",
                                                       "hauteur", "temps_lecture_ms"))), by = "participant") |>
  left_join(profils, by = "participant")
juge_produit <- essais |>
  pivot_longer(c(choisi_id, rejete_id), names_to = "role", values_to = "produit") |>
  group_by(juge = participant, produit) |>
  summarise(n_choisie = sum(role == "choisi_id"), n_vue = n(), .groups = "drop") |>
  complete(juge, produit = produits$produit, fill = list(n_choisie = 0L, n_vue = 0L)) |>
  mutate(score = ifelse(n_vue > 0, n_choisie / n_vue, NA_real_)) |>
  left_join(produits, by = "produit") |> select(juge, produit, code, libelle, n_choisie, n_vue, score)
juge_produit_large <- juge_produit |> select(juge, code, n_choisie) |> pivot_wider(names_from = code, values_from = n_choisie)
juge_profil   <- profils |> rename(juge = participant) |>
  left_join(select(participants, juge = participant, any_of(qualite)), by = "juge")
juge_fusionne <- left_join(juge_produit_large, juge_profil, by = "juge")
if (!is.null(legitimite))
  juge_fusionne <- left_join(juge_fusionne, select(legitimite, juge, n_legitimes, starts_with("L")), by = "juge")

# --- Types des variables (conservés dans les fichiers RDS et RData) -----------------
# Les échelles 1 à 5 sont ordinales ; les indicatrices 0/1 restent entières.
# Les identifiants, codes postaux, textes libres et réponses multiples restent du texte.
variables_categories <- c("statut", "secteur", "boursier", "csp_parent1", "csp_parent2",
  "parents_education_nationale", "profil", "csp_repondant", "lien_education_nationale",
  "secteur_travail", "a_enfants", "choisi_cote", "a_verifier")
variables_echelles <- as.vector(outer(c("attentes", "gestion", "engagement"),
                                     c("avant", "vacances", "rentree"), paste, sep = "_"))
typer_tableau <- function(d) {
  if (is.null(d)) return(d)
  for (nom in intersect(names(d), variables_categories)) d[[nom]] <- factor(d[[nom]])
  for (nom in intersect(names(d), variables_echelles)) {
    x <- as.character(d[[nom]])
    if (any(!is.na(x) & !x %in% as.character(1:5)))
      stop("Valeur hors de l'échelle 1–5 dans ", nom, " : vérifier le questionnaire.")
    d[[nom]] <- ordered(x, levels = as.character(1:5))
  }
  if ("age" %in% names(d) && is.character(d$age)) {
    niveaux <- unique(d$age[!is.na(d$age)])
    # Classer les tranches par leur première borne ; « Moins de » vient en premier.
    bornes <- suppressWarnings(as.numeric(sub("^[^0-9]*([0-9]+).*", "\\1", niveaux)))
    bornes[grepl("^Moins de", niveaux)] <- -Inf
    if (anyNA(bornes)) stop("Tranche d'âge inconnue : préciser son ordre dans typer_tableau().")
    d$age <- ordered(d$age, levels = niveaux[order(bornes)])
  }
  for (nom in names(d)) {
    x <- d[[nom]]
    # Ne jamais tronquer les proportions, scores ou médianes décimales.
    if (is.double(x) && !is.object(x) &&
        !nom %in% c("score", "part_choisie", "part_choix_droite", "rt_median_ms") &&
        all(is.na(x) | (is.finite(x) & x == trunc(x) & abs(x) <= .Machine$integer.max)))
      d[[nom]] <- as.integer(x)
  }
  d
}
for (nom_tableau in c("juge_produit", "juge_profil", "juge_fusionne", "base_complete",
                      "classement", "participants", "legitimite", "profils", "essais"))
  assign(nom_tableau, typer_tableau(get(nom_tableau)))

# --- 6. Écrire (le dossier « resultats » est reconstruit à neuf) -----------------------
unlink(dossier_sortie, recursive = TRUE)
dir.create(dossier_sortie, recursive = TRUE)
ecrire <- function(x, nom) write.csv(x, file.path(dossier_sortie, nom), row.names = FALSE, fileEncoding = "UTF-8")
ecrire(juge_produit, "juge_produit.csv");  ecrire(juge_profil, "juge_profil.csv")
ecrire(juge_fusionne, "juge_fusionne.csv"); ecrire(base_complete, "base_complete.csv")
if (!is.null(legitimite)) ecrire(legitimite, "legitimite.csv")

# Formats natifs R : un objet par RDS et tous les tableaux dans analyse.RData.
objets_a_sauvegarder <- c("juge_produit", "juge_profil", "juge_fusionne",
                         "base_complete", "classement", "participants")
if (!is.null(legitimite)) objets_a_sauvegarder <- c(objets_a_sauvegarder, "legitimite")
for (nom in objets_a_sauvegarder)
  saveRDS(get(nom), file.path(dossier_sortie, paste0(nom, ".rds")))
save(list = objets_a_sauvegarder, file = file.path(dossier_sortie, "analyse.RData"))

# Fichier lu par le site : mêmes tableaux, mais juge_profil et juge_fusionne contiennent aussi
# les participants qui ont validé la page de lecture sans terminer (écartés ou abandons).
local({
  jp <- juge_profil
  if (!is.null(legitimite)) {
    autres <- legitimite$juge[!legitimite$juge %in% juges]
    if (length(autres) > 0)
      jp <- bind_rows(jp, participants_tous |> filter(participant %in% autres) |>
                        mutate(complet = FALSE) |> select(juge = participant, any_of(qualite)))
    jp <- left_join(jp, select(legitimite, juge, ecarte, n_legitimes), by = "juge")
  }
  jf <- full_join(juge_produit_large, jp, by = "juge")
  if (!is.null(legitimite)) jf <- left_join(jf, select(legitimite, juge, starts_with("L")), by = "juge")
  env <- new.env()
  env$juge_profil   <- typer_tableau(jp)
  env$juge_fusionne <- typer_tableau(jf)
  env$juge_produit  <- juge_produit
  env$base_complete <- base_complete
  env$classement    <- classement
  env$legitimite    <- legitimite
  env$participants  <- participants
  env$revendications <- as.data.frame(produits)
  env$date_donnees  <- file.mtime(fichier)
  env$fichier_donnees <- basename(fichier)
  save(list = ls(env), envir = env, file = file.path(dossier_script, "etude_perception.RData"))
  cat("Fichier du site écrit :", file.path(dossier_script, "etude_perception.RData"), "\n")
})

# --- 7. Rapport court ---------------------------------------------------------------------
cat("\n==================================================\n")
cat(" ÉTUDE :", res$etiquette, "| juges complets :", length(juges), "\n")
cat("==================================================\n")
if ("statut" %in% names(juge_profil)) { cat("\nRépartition par statut :\n"); print(table(juge_profil$statut)) }
cat("\nClassement (part de fois où la revendication est choisie quand elle est proposée) :\n")
print(as.data.frame(mutate(classement, libelle = substr(libelle, 1, 50))), row.names = FALSE)
if (!is.null(legitimite)) {
  cat("\nLégitimité perçue (% de participants ayant coché la revendication, écartés inclus ; n =", nrow(legitimite), ") :\n")
  leg <- tibble(code = sprintf("R%02d", seq_along(libelles)), libelle = substr(libelles, 1, 50),
                pct_legitime = round(100 * colMeans(select(legitimite, starts_with("L"))), 1))
  print(as.data.frame(arrange(leg, pct_legitime)), row.names = FALSE)
}
cat("\nQualité des réponses (a_verifier = OUI : toujours le même côté, ou très rapide) :\n")
print(as.data.frame(select(participants, any_of(c("participant", "duree_totale_s", "part_choix_droite",
                                                  "rt_median_ms", "a_verifier")))), row.names = FALSE)
cat("\nTableaux écrits dans :", normalizePath(dossier_sortie), "\n")
cat("Objets disponibles dans R : juge_produit, juge_profil, juge_fusionne, base_complete (+ classement, participants)\n")
# Les 4 tableaux s'ouvrent dans RStudio (le principal, juge_fusionne, au premier plan)
if (interactive()) { View(base_complete); View(juge_profil); View(juge_produit); View(juge_fusionne) }
