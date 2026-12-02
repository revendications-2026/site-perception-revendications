# ============================================================================
# COMMUN.R : préparation partagée par toutes les pages du site
# (reprise des blocs setup, localisation et calc-* du document de classe Doc_mere)
# Lit etude_perception.RData, produit par scripts/2_analyser_donnees.R.
# ============================================================================


# ---- Packages, données et fonctions communes -------------------------------
library(dplyr)
library(ggplot2)
library(forcats)
library(scales)
library(FactoMineR)
library(ggrepel)

theme_set(theme_minimal(base_size = 12))

# base_complete, juge_produit, juge_profil, juge_fusionne, legitimite,
# revendications, classement
load("etude_perception.RData")

idf <- c("77", "78", "91", "92", "93", "94", "95")
repondants <- juge_fusionne |>
  rename(participant = juge) |>
  mutate(departement = substr(code_postal, 1, 2),
         zone = case_when(departement == "75" ~ "Paris",
                          departement %in% idf ~ "Reste de l'Île-de-France",
                          !is.na(departement) ~ "Hors Île-de-France")) |>
  # échelles 1 à 5 : rangées en facteurs ordonnés par le script de lecture -> nombres pour les moyennes
  mutate(across(matches("^(attentes|gestion|engagement)_(avant|vacances|rentree)$"),
                ~ as.numeric(as.character(.x))),
         across(where(is.factor) & !matches("^age$"), as.character))

n_inscrits <- nrow(repondants)
rep <- repondants |> filter(complet)     # questionnaires complets
n_rep <- nrow(rep)

n_statut <- function(s) sum(rep$statut == s)
n_lyc   <- n_statut("Lycéen·ne")
n_etu   <- n_statut("Étudiant·e")
n_autre <- n_statut("Autre")
n_en    <- sum(rep$lien_education_nationale == "Oui", na.rm = TRUE)
n_par   <- sum(rep$profil == "parent", na.rm = TRUE)

pct <- function(x, n = n_rep) percent(x / n, accuracy = 1)

# Code couleur commun à toutes les figures
couleurs_statut <- c("Lycéen·ne" = "#2c7fb8",
                     "Étudiant·e" = "#7fcdbb",
                     "Autre" = "#fdae61")

# Mise en forme commune des tableaux flextable
library(flextable)
set_flextable_defaults(font.size = 10, padding = 3, big.mark = " ",
                       decimal.mark = ",", theme_fun = theme_vanilla)

lyc_etu <- c("Lycéen·ne", "Étudiant·e")
non_rep <- c("Je ne sais pas", "Je préfère ne pas répondre", "Non renseigné")

fmt_p <- function(p) ifelse(is.na(p), "", ifelse(p < 0.001, "< 0,001",
                     formatC(p, format = "f", digits = 3, decimal.mark = ",")))
fmt_n_pct <- function(n, N) paste0(n, " (", round(100 * n / N), " %)")

# Simplifie les intitulés de CSP : on retire les exemples entre parenthèses
court <- function(x) trimws(sub("\\s*\\(.*$", "", x))

# Tableau de fréquences par groupe (par défaut le statut), avec test du
# khi-deux entre les groupes (p simulée, hors non-réponses)
# vars : vecteur nommé c(variable = "Libellé affiché")
tab_freq <- function(d, vars, groupes = lyc_etu, test = TRUE, par = "statut") {
  d <- d[as.character(d[[par]]) %in% groupes, ]
  d$.grp <- as.character(d[[par]])
  N <- table(factor(d$.grp, levels = groupes))
  lignes <- lapply(names(vars), function(v) {
    x <- as.character(d[[v]])
    x[is.na(x) | x == ""] <- "Non renseigné"
    niv <- names(sort(table(x), decreasing = TRUE))
    niv <- c(setdiff(niv, non_rep), intersect(non_rep, niv))
    t <- table(factor(x, levels = niv), factor(d$.grp, levels = groupes))
    out <- data.frame(Variable = vars[[v]], Modalite = niv)
    for (g in groupes) out[[g]] <- fmt_n_pct(t[, g], N[g])
    if (length(groupes) > 1) out$Total <- fmt_n_pct(rowSums(t), sum(N))
    if (test) {
      tt <- t[!rownames(t) %in% non_rep, , drop = FALSE]
      tt <- tt[rowSums(tt) > 0, , drop = FALSE]
      set.seed(1)
      p <- if (nrow(tt) > 1) suppressWarnings(
        chisq.test(tt, simulate.p.value = TRUE, B = 5000)$p.value) else NA
      out$p <- c(fmt_p(p), rep("", nrow(out) - 1))
    }
    out
  })
  res <- do.call(rbind, lignes)
  entetes <- setNames(as.list(names(res)), names(res))
  entetes$Modalite <- "Modalité"
  for (g in groupes) entetes[[g]] <- paste0(g, "\n(N = ", N[g], ")")
  if ("Total" %in% names(res)) entetes$Total <- paste0("Total\n(N = ", sum(N), ")")
  flextable(res) |>
    set_header_labels(values = entetes) |>
    merge_v(j = "Variable") |>
    valign(j = "Variable", valign = "top") |>
    bold(j = "Variable") |>
    hline(i = cumsum(sapply(lignes, nrow))[-length(lignes)],
          border = officer::fp_border(color = "grey60")) |>
    align(j = -(1:2), align = "center", part = "all") |>
    autofit()
}

# ---- Localisation (département, zone) --------------------------------------
# departement et zone sont calculés dans le bloc setup (à partir du code postal)
rep <- rep |> mutate(dep = departement)

noms_dep <- c(
  "01"="Ain","02"="Aisne","03"="Allier","04"="Alpes-de-Haute-Provence",
  "05"="Hautes-Alpes","06"="Alpes-Maritimes","07"="Ardèche","08"="Ardennes",
  "09"="Ariège","10"="Aube","11"="Aude","12"="Aveyron","13"="Bouches-du-Rhône",
  "14"="Calvados","15"="Cantal","16"="Charente","17"="Charente-Maritime",
  "18"="Cher","19"="Corrèze","20"="Corse","21"="Côte-d'Or","22"="Côtes-d'Armor",
  "23"="Creuse","24"="Dordogne","25"="Doubs","26"="Drôme","27"="Eure",
  "28"="Eure-et-Loir","29"="Finistère","30"="Gard","31"="Haute-Garonne",
  "32"="Gers","33"="Gironde","34"="Hérault","35"="Ille-et-Vilaine","36"="Indre",
  "37"="Indre-et-Loire","38"="Isère","39"="Jura","40"="Landes",
  "41"="Loir-et-Cher","42"="Loire","43"="Haute-Loire","44"="Loire-Atlantique",
  "45"="Loiret","46"="Lot","47"="Lot-et-Garonne","48"="Lozère",
  "49"="Maine-et-Loire","50"="Manche","51"="Marne","52"="Haute-Marne",
  "53"="Mayenne","54"="Meurthe-et-Moselle","55"="Meuse","56"="Morbihan",
  "57"="Moselle","58"="Nièvre","59"="Nord","60"="Oise","61"="Orne",
  "62"="Pas-de-Calais","63"="Puy-de-Dôme","64"="Pyrénées-Atlantiques",
  "65"="Hautes-Pyrénées","66"="Pyrénées-Orientales","67"="Bas-Rhin",
  "68"="Haut-Rhin","69"="Rhône","70"="Haute-Saône","71"="Saône-et-Loire",
  "72"="Sarthe","73"="Savoie","74"="Haute-Savoie","75"="Paris",
  "76"="Seine-Maritime","77"="Seine-et-Marne","78"="Yvelines",
  "79"="Deux-Sèvres","80"="Somme","81"="Tarn","82"="Tarn-et-Garonne","83"="Var",
  "84"="Vaucluse","85"="Vendée","86"="Vienne","87"="Haute-Vienne","88"="Vosges",
  "89"="Yonne","90"="Territoire de Belfort","91"="Essonne",
  "92"="Hauts-de-Seine","93"="Seine-Saint-Denis","94"="Val-de-Marne",
  "95"="Val-d'Oise","97"="Outre-mer")

n_paris  <- sum(rep$zone == "Paris", na.rm = TRUE)
n_idf    <- sum(rep$zone == "Reste de l'Île-de-France", na.rm = TRUE)
n_prov   <- sum(rep$zone == "Hors Île-de-France", na.rm = TRUE)
n_dep    <- n_distinct(na.omit(rep$dep))

deps <- rep |> filter(!is.na(dep)) |> count(dep, sort = TRUE)
cp   <- rep |> filter(!is.na(code_postal)) |> count(code_postal, sort = TRUE)
top_cp <- head(cp, 3)

top_prov <- rep |> filter(zone == "Hors Île-de-France") |>
  count(dep, sort = TRUE) |> slice_head(n = 3) |>
  mutate(txt = paste0(noms_dep[dep], " (", n, ")"))
texte_prov <- paste0(paste(top_prov$txt[1:2], collapse = ", "),
                     " et ", top_prov$txt[3])

n_lyc_paris <- sum(rep$statut == "Lycéen·ne" & rep$zone == "Paris", na.rm = TRUE)
n_etu_paris <- sum(rep$statut == "Étudiant·e" & rep$zone == "Paris", na.rm = TRUE)

# ---- Lycéens et étudiants : milieu, profils de ménage, scores des revendications ---
jeunes <- rep |> filter(statut %in% lyc_etu)
prop_g <- function(cond, g) {
  d <- jeunes[jeunes$statut == g, ]
  pct(sum(cond(d), na.rm = TRUE), nrow(d))
}
bours   <- function(d) d$boursier == "Oui"
public  <- function(d) d$secteur == "Public"
par_en  <- function(d) grepl("^Oui", d$parents_education_nationale)
cadre   <- function(d) grepl("^Cadres", d$csp_parent1) | grepl("^Cadres", d$csp_parent2)

# --- Indice de milieu économique (voir section dédiée) -----------------------
# PCS regroupée (nomenclature DEPP) : rang 1 à 4 ; retraités classés « moyenne »
pcs_groupe <- function(x) {
  x <- as.character(x)
  case_when(grepl("^Cadres", x)                    ~ "Très favorisée",
            grepl("^Professions interm", x)        ~ "Favorisée",
            grepl("^Agric|^Artisans|^Employ|^Retrait", x) ~ "Moyenne",
            grepl("^Ouvriers|^Autres personnes", x) ~ "Défavorisée")
}
niv_pcs  <- c("Très favorisée", "Favorisée", "Moyenne", "Défavorisée")
rang_pcs <- c("Défavorisée" = 1, "Moyenne" = 2, "Favorisée" = 3, "Très favorisée" = 4)
niv_milieu <- c("Aisé", "Intermédiaire", "Modeste")
couleurs_milieu <- c("Aisé" = "#1b7837", "Intermédiaire" = "#a6dba0",
                     "Modeste" = "#c2a5cf")
niv_menage <- c("Deux parents cadres", "Un parent cadre", "Professions intermédiaires",
                "Employés et indépendants", "Classes populaires")
couleurs_menage <- setNames(c("#1b7837", "#7fbf7b", "#e6ab02", "#af8dc3", "#762a83"),
                            niv_menage)

jeunes <- jeunes |>
  mutate(
    pcs1 = pcs_groupe(csp_parent1),
    pcs2 = pcs_groupe(csp_parent2),
    r1 = rang_pcs[pcs1], r2 = rang_pcs[pcs2],
    # un seul parent renseigné : on double son rang
    score_pcs = case_when(!is.na(r1) & !is.na(r2) ~ r1 + r2,
                          !is.na(r1) ~ 2 * r1, !is.na(r2) ~ 2 * r2),
    score_milieu = score_pcs - 2 * (boursier %in% "Oui"),
    milieu = cut(score_milieu, c(-Inf, 4, 6, Inf),
                 labels = rev(niv_milieu)) |> factor(levels = niv_milieu),
    pcs_max = names(rang_pcs)[pmax(r1, r2, na.rm = TRUE)] |>
      factor(levels = niv_pcs),
    # Profil du ménage : combinaison des PCS des deux parents
    menage = case_when(
      pcs1 %in% "Très favorisée" & pcs2 %in% "Très favorisée" ~ "Deux parents cadres",
      pcs1 %in% "Très favorisée" | pcs2 %in% "Très favorisée" ~ "Un parent cadre",
      pcs1 %in% "Favorisée" | pcs2 %in% "Favorisée"           ~ "Professions intermédiaires",
      pcs1 %in% "Moyenne" | pcs2 %in% "Moyenne"               ~ "Employés et indépendants",
      pcs1 %in% "Défavorisée" | pcs2 %in% "Défavorisée"       ~ "Classes populaires") |>
      factor(levels = niv_menage),
    zone = factor(zone, levels = c("Paris", "Reste de l'Île-de-France",
                                   "Hors Île-de-France")),
    secteur2 = case_when(secteur %in% c("Public", "Privé") ~ as.character(secteur)),
    boursier2 = case_when(boursier %in% c("Oui", "Non") ~ as.character(boursier))
  )

# --- Préférences pour les revendications (scores individuels) ---------------
lib_court <- c(R01 = "Rénover les établissements", R02 = "Embaucher du personnel",
               R03 = "Repenser les rythmes", R04 = "Élargir l'accès au supérieur",
               R05 = "Représentants étudiants", R06 = "Bourses et APL",
               R07 = "Repas à 1 €", R08 = "Homogénéiser les frais",
               R09 = "Logements étudiants", R10 = "Violences policières")
scores <- juge_produit |>
  mutate(code = as.character(code)) |>
  select(participant = juge, code, score) |>
  inner_join(select(jeunes, participant, statut, secteur2, boursier2, milieu, menage),
             by = "participant") |>
  mutate(revendication = factor(lib_court[code],
                                levels = lib_court[names(sort(tapply(score, code, mean)))]))

# Score moyen par revendication et par groupe, avec IC 95 %
fig_pref <- function(var, couleurs, titre_leg) {
  scores |>
    filter(!is.na(.data[[var]])) |>
    group_by(revendication, g = .data[[var]]) |>
    summarise(m = mean(score), se = sd(score) / sqrt(n()), .groups = "drop") |>
    mutate(g = factor(g, levels = names(couleurs))) |>
    ggplot(aes(m, revendication, colour = g)) +
    geom_pointrange(aes(xmin = m - 1.96 * se, xmax = m + 1.96 * se),
                    position = position_dodge(width = 0.6), size = 0.3) +
    scale_colour_manual(values = couleurs) +
    scale_x_continuous(labels = label_percent()) +
    labs(x = "Part des comparaisons où la revendication est choisie",
         y = NULL, colour = titre_leg) +
    theme(legend.position = "top")
}

# Tests par revendication (Wilcoxon à 2 groupes, Kruskal-Wallis au-delà),
# p brute et p ajustée (Holm) pour les 10 tests
test_pref <- function(var) {
  d <- scores[!is.na(scores[[var]]), ]
  res <- lapply(split(d, d$revendication, drop = TRUE), function(s) {
    g <- factor(s[[var]])
    p <- if (nlevels(g) == 2) wilcox.test(s$score ~ g, exact = FALSE)$p.value
         else kruskal.test(s$score, g)$p.value
    data.frame(revendication = s$revendication[1], p = p)
  })
  bind_rows(res) |> mutate(p_holm = p.adjust(p, "holm"))
}
tab_pref <- function(var, couleurs) {
  moy <- scores |>
    filter(!is.na(.data[[var]])) |>
    group_by(revendication, g = as.character(.data[[var]])) |>
    summarise(m = percent(mean(score), accuracy = 1), .groups = "drop") |>
    tidyr::pivot_wider(names_from = g, values_from = m)
  t <- test_pref(var) |>
    left_join(moy, by = "revendication") |>
    arrange(desc(revendication)) |>
    mutate(revendication = as.character(revendication),
           p = fmt_p(p), p_holm = fmt_p(p_holm)) |>
    select(revendication, all_of(names(couleurs)), p, p_holm)
  flextable(t) |>
    set_header_labels(revendication = "Revendication", p_holm = "p (Holm)") |>
    align(j = -1, align = "center", part = "all") |>
    autofit()
}
# Phrase listant les revendications significativement différentes
# (avec le score moyen de chaque groupe entre parenthèses)
min1 <- function(x) paste0(tolower(substr(x, 1, 1)), substring(x, 2))
diff_txt <- function(var, seuil = 0.05, noms = NULL) {
  t <- test_pref(var) |> filter(p < seuil)
  if (!nrow(t)) return("aucune revendication ne présente de différence significative (p < 0,05)")
  moy <- scores |>
    filter(!is.na(.data[[var]]), revendication %in% t$revendication) |>
    group_by(revendication, g = as.character(.data[[var]])) |>
    summarise(m = mean(score), .groups = "drop") |>
    mutate(g = if (is.null(noms)) g else noms[g]) |>
    group_by(revendication) |>
    summarise(txt = paste0(g, " : ", percent(m, accuracy = 1), collapse = " ; "))
  t <- left_join(t, moy, by = "revendication")
  paste0("les différences sont significatives (p < 0,05, sans correction) pour ",
         paste0(min1(as.character(t$revendication)), " (", t$txt, ")", collapse = ", "))
}

# ---- Indice de milieu économique -------------------------------------------
n_j <- nrow(jeunes)
n_milieu_ok <- sum(!is.na(jeunes$milieu))
p_mil <- function(m, d = jeunes) pct(sum(d$milieu %in% m), sum(!is.na(d$milieu)))
p_mil_zone <- function(m, z) p_mil(m, filter(jeunes, zone == z))
p_mil_stat <- function(m, s) p_mil(m, filter(jeunes, statut == s))

# ---- Profils de ménage -----------------------------------------------------
prof <- jeunes |>
  filter(!is.na(menage)) |>
  group_by(menage) |>
  summarise(n = n(),
            bours = mean(boursier %in% "Oui"),
            en = mean(grepl("^Oui", parents_education_nationale)),
            en2 = mean(parents_education_nationale %in% "Oui, mes deux parents"),
            etu = mean(statut == "Étudiant·e"),
            paris = mean(zone %in% "Paris"),
            prov = mean(zone %in% "Hors Île-de-France"),
            prive = mean(secteur %in% "Privé"),
            .groups = "drop")
P <- function(m, v) percent(prof[[v]][prof$menage == m], accuracy = 1)
N <- function(m) prof$n[prof$menage == m]
n_prof <- sum(prof$n)
# Score moyen d'une revendication pour un profil
S <- function(code, m) {
  sel <- as.character(scores$revendication) == lib_court[[code]] &
         as.character(scores$menage) %in% m
  percent(mean(scores$score[sel]), accuracy = 1)
}

# ---- Secteur public / privé ------------------------------------------------
n_prive <- sum(jeunes$secteur2 %in% "Privé")
n_public <- sum(jeunes$secteur2 %in% "Public")
prv <- filter(jeunes, secteur2 == "Privé")
pub <- filter(jeunes, secteur2 == "Public")
couleurs_secteur <- c("Public" = "#4575b4", "Privé" = "#d73027")

# ---- Boursiers -------------------------------------------------------------
couleurs_bours <- c("Oui" = "#e08214", "Non" = "#8073ac")
bo <- filter(jeunes, boursier2 == "Oui")
nb <- filter(jeunes, boursier2 == "Non")
p_cadre <- function(d) pct(sum(d$pcs_max %in% "Très favorisée"), nrow(d))
p_prov  <- function(d) pct(sum(d$zone %in% "Hors Île-de-France"), nrow(d))
