# ============================================================================
# PERIODE_SETUP.R : préparation de la partie « Période » (environnement `ana`).
# Utilisé par pages/periode.qmd et pages/annexes.qmd. À charger après scripts/commun.R.
# ============================================================================

ana <- new.env()
local(envir = ana, {
  library(ggplot2)
  library(patchwork)
  library(flextable)

  # Adresse de la version interactive (GitHub Pages)
  lien_interactif <- "https://youri123456789.github.io/frise-mouvement-lyceen-2026/"

  # ---- Données ---------------------------------------------------------------
  # Répondants analysés : ceux du document principal ; les notes sont des facteurs ordonnés -> numériques
  rep <- get("rep", envir = globalenv())

  periodes  <- c(avant = "Avant", vacances = "Pendant", rentree = "Après")
  questions <- c(attentes = "Réponses aux attentes", gestion = "Gestion des manifestations et des blocus",
                 engagement = "Engagement personnel")

  # Vérification : si une variable manque dans les nouvelles données, on s'arrête avec un message clair
  attendues <- c("statut", as.vector(outer(names(questions), names(periodes), paste, sep = "_")))
  manquantes <- setdiff(attendues, names(rep))
  if (length(manquantes) > 0) stop("Variables absentes des données : ", paste(manquantes, collapse = ", "))
  for (v in setdiff(attendues, "statut")) rep[[v]] <- as.numeric(as.character(rep[[v]]))

  groupes <- list("Ensemble" = rep,
                  "Lycéens" = rep[rep$statut == "Lycéen·ne", ],
                  "Étudiants" = rep[rep$statut == "Étudiant·e", ],
                  "Adultes et parents" = rep[rep$statut == "Autre", ])

  # ---- Événements affichés en haut de la figure 1 (à compléter ici si besoin) ----
  evenements <- data.frame(
    periode = c(1, 1, 1, 2, 2, 2, 2, 3, 3, 3),
    date    = c("1er oct.", "4-6 oct.", "17 oct.", "18 oct.", "23 oct.", "26 oct.", "31 oct.",
                "2-3 nov.", "4 nov.", "5 nov."),
    libelle = c("Cellule interministérielle de crise", "Lancement des « cinq chantiers »",
                "Journée « vie chère », violences", "Allocution présidentielle",
                "Lycéens reçus à l'Élysée", "Annonces : Parcoursup, classes, bâtiments",
                "70 000 policiers et gendarmes", "Blocus sous surveillance policière",
                "« Bloquer un lycée est illégal »", "Grève interprofessionnelle"))

  # ---- Charte graphique (reprise de la frise) --------------------------------
  col_per  <- c("#3D5170", "#7A6438", "#476650")      # texte des trois périodes
  fond_per <- c("#EDF0F4", "#F3EFE7", "#ECF1EC")      # fonds des trois périodes
  encre    <- "#1F1E1C"; gris_txt <- "#6B6A65"; gris_ligne <- "#E6E6E3"
  col_ind  <- c("#B5473A", "#6B4E71", "#2F4858")      # attentes / gestion / engagement
  col_grp  <- c("Lycéens" = "#2F4858", "Étudiants" = "#6B4E71")
  col_sens <- c("#C0613B", "#E3E0D9", "#3E6E8E")      # plus basse / identique / plus haute
  col_tab  <- "#3D5170"                               # en-têtes des tableaux

  # Fond arrondi d'une période (utilisé dans toutes les figures)
  fond_arrondi <- function(i, ymin, ymax, alpha = 1)
    annotation_custom(grid::roundrectGrob(r = grid::unit(8, "pt"),
                                          gp = grid::gpar(fill = grDevices::adjustcolor(fond_per[i], alpha), col = NA)),
                      xmin = i - 0.48, xmax = i + 0.48, ymin = ymin, ymax = ymax)

  theme_rapport <- theme_minimal(base_size = 11) +
    theme(plot.background = element_rect(fill = "#f6f1e7", colour = NA), text = element_text(colour = encre), axis.text = element_text(colour = gris_txt),
          panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = gris_ligne),
          strip.text = element_text(face = "bold", size = 11, colour = encre),
          legend.position = "bottom", legend.title = element_blank(), plot.title.position = "plot")

  # ---- Fonctions de calcul ---------------------------------------------------
  note <- function(x, q, p) x[[paste0(q, "_", p)]]
  pct  <- function(x, k) 100 * mean(x %in% k)
  # part (%) de personnes dont la réponse monte / baisse entre deux périodes
  monte  <- function(x, q, p1, p2) 100 * mean(note(x, q, p2) > note(x, q, p1))
  baisse <- function(x, q, p1, p2) 100 * mean(note(x, q, p2) < note(x, q, p1))
  # mise en forme des pourcentages dans le texte : « 94 % » (espace insécable)
  f <- function(x) paste0(round(x), " %")

  # ---- Chiffres cités dans le texte (recalculés à chaque rendu) --------------
  L <- groupes$Lycéens; E <- groupes$Étudiants
  st <- list(
    n          = nrow(rep), n_lyc = nrow(L), n_etu = nrow(E),
    part_jeunes = 100 * (nrow(L) + nrow(E)) / nrow(rep),
    fav_max    = max(sapply(c("attentes", "gestion"), function(q)
                   sapply(names(periodes), function(p) pct(note(rep, q, p), 4:5)))),
    att_bas    = sapply(names(periodes), function(p) pct(note(rep, "attentes", p), 1:2)),
    att_1      = pct(note(rep, "attentes", "avant"), 1),
    att_haut_v = pct(note(rep, "attentes", "vacances"), 4:5),
    att_monte  = monte(rep, "attentes", "avant", "vacances"),
    att_baisse = baisse(rep, "attentes", "avant", "vacances"),
    ges_bas    = sapply(names(periodes), function(p) pct(note(rep, "gestion", p), 1:2)),
    ges_1      = range(sapply(names(periodes), function(p) pct(note(rep, "gestion", p), 1))),
    ges_lyc    = sapply(names(periodes), function(p) pct(note(L, "gestion", p), 1:2)),
    ges_etu    = sapply(names(periodes), function(p) pct(note(E, "gestion", p), 1:2)),
    eng_lyc    = sapply(names(periodes), function(p) pct(note(L, "engagement", p), 4:5)),
    eng_etu    = sapply(names(periodes), function(p) pct(note(E, "engagement", p), 4:5)))

  # ---- Légendes des figures ----
  cap1 <- paste0("Évolution des trois indicateurs (ensemble des répondants, n = ", nrow(rep), "), avec les principaux événements de chaque période.")
  cap2 <- paste0("Changements de réponse d'une période à la suivante, pour les mêmes personnes (ensemble des répondants, n = ", nrow(rep), "). Chaque barre se lit de gauche à droite : part des répondants dont la réponse est plus basse qu'à la période précédente (orange), identique (gris) ou plus haute (bleu). Une réponse plus haute signifie être plus d'accord, juger la gestion plus satisfaisante ou se sentir plus engagé·e, selon la question.")
  cap3 <- paste0("Comparaison des lycéens (n = ", nrow(L), ") et des étudiants (n = ", nrow(E), ") : part de réponses 1-2 pour les attentes et la gestion, part de réponses 4-5 pour l'engagement.")
})
