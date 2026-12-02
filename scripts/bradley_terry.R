# ============================================================================
# BRADLEY_TERRY.R : modèle de Bradley-Terry (algorithme MM, bootstrap par participant)
# et comparaison des classements entre groupes (test de permutation).
# Reprise des blocs calc-bt et calc-bt-groupes de Doc_mere_complet.qmd.
# Les calculs (bootstrap, permutations) prennent du temps : le résultat est gardé dans
# resultats/bradley_terry_cache.rds et recalculé seulement quand les données changent.
# À charger après scripts/commun.R.
# ============================================================================

# --- Données : une ligne par comparaison, restreinte aux répondants analysés --
codes <- sprintf("R%02d", 1:10)
n_it  <- length(codes)
lib_long <- setNames(as.character(classement$libelle),
                     as.character(classement$code))[codes]
ids <- as.character(rep$participant)

essais_bt <- base_complete |>
  mutate(participant = as.character(participant)) |>
  filter(participant %in% ids) |>
  transmute(participant, gagnant = as.integer(choisi_id),
            perdant = as.integer(rejete_id))
stopifnot(!anyNA(essais_bt), all(essais_bt$gagnant %in% 1:n_it),
          all(essais_bt$perdant %in% 1:n_it))

# M : une ligne par participant, une colonne par couple (gagnant, perdant),
# rangées par colonne (indice = gagnant + (perdant - 1) * n_it)
ag <- essais_bt |>
  count(r = match(participant, ids), j = gagnant + (perdant - 1L) * n_it)
M <- matrix(0, length(ids), n_it^2)
M[cbind(ag$r, ag$j)] <- ag$n

# --- Estimation de Bradley-Terry (algorithme MM) ----------------------------
wmat <- function(v) {                      # victoires + 0,5 fictif par paire
  w <- matrix(v, n_it, n_it) + 0.5
  diag(w) <- 0
  w
}
bt_mm <- function(w, tol = 1e-10, maxit = 2000) {
  N <- w + t(w); W <- rowSums(w); p <- rep(1, nrow(w))
  for (it in seq_len(maxit)) {
    pn <- W / rowSums(N / outer(p, p, "+"))
    pn <- pn / exp(mean(log(pn)))
    conv <- max(abs(log(pn) - log(p))) < tol
    p <- pn
    if (conv) break
  }
  p
}
p_de <- function(theta) 1 / (1 + exp(-theta))   # proba de battre une revendication moyenne

# Estimation + bootstrap par participant pour un sous-groupe (indices de lignes de M)
bt_boot <- function(idx, B = 300) {
  Mg <- M[idx, , drop = FALSE]
  est <- log(bt_mm(wmat(colSums(Mg))))
  bs <- replicate(B, log(bt_mm(wmat(colSums(
    Mg[sample.int(nrow(Mg), replace = TRUE), , drop = FALSE])))))
  q <- function(x, pr) apply(x, 1, quantile, probs = pr, names = FALSE)
  rk <- apply(-bs, 2, rank, ties.method = "min")
  data.frame(code = codes, theta = est,
             p = p_de(est), p_lo = p_de(q(bs, .025)), p_hi = p_de(q(bs, .975)),
             rang = rank(-est, ties.method = "min"),
             rang_lo = q(rk, .025), rang_hi = q(rk, .975),
             p_premier = rowMeans(rk == 1))
}

cle_cache <- paste(fichier_lu, nrow(base_complete), n_rep, sep = "|")
fichier_cache <- file.path("resultats", "bradley_terry_cache.rds")
cache <- if (file.exists(fichier_cache)) readRDS(fichier_cache) else NULL
if (!is.null(cache) && identical(cache$cle, cle_cache)) {
  bt_glob <- cache$bt_glob
} else {
  set.seed(2026)
  bt_glob <- bt_boot(seq_len(nrow(M)), B = 500)
  cache <- NULL
}
bt_glob$brut <- classement$part_choisie[match(bt_glob$code, as.character(classement$code))]
ordre_glob <- bt_glob$code[order(bt_glob$rang)]
g1 <- bt_glob[order(bt_glob$rang), ]
rho <- cor(bt_glob$p, bt_glob$brut, method = "spearman")
cl <- function(code) paste0("« ", lib_court[[code]], " »")
ic <- function(i) paste0("IC 95 % ", percent(g1$p_lo[i], accuracy = 1), " – ",
                         percent(g1$p_hi[i], accuracy = 1))
sol <- g1$rang_hi - g1$rang_lo <= 1
txt_rangs <- paste0(
  if (any(sol)) paste0("Les rangs de ", paste(vapply(g1$code[sol], cl, ""), collapse = ", "),
                       " sont bien établis (intervalle de rang d'au plus une position). ")
  else "Aucun rang n'est établi à une position près. ",
  "Quand les intervalles de rang de deux revendications se chevauchent largement, leur ordre relatif ne doit pas être interprété : la différence d'urgence entre elles est inférieure à l'incertitude de l'échantillon.")

couleurs_zone <- c("Paris" = "#253494", "Reste de l'Île-de-France" = "#41b6c4",
                   "Hors Île-de-France" = "#fdae61")

# Une ligne par répondant analysé, avec toutes les covariables de regroupement
dfg <- rep |>
  select(participant, statut, zone) |>
  mutate(participant = as.character(participant), statut = as.character(statut)) |>
  left_join(jeunes |>
              mutate(participant = as.character(participant)) |>
              select(participant, milieu, menage, secteur2, boursier2),
            by = "participant")
stopifnot(identical(dfg$participant, ids))

# Test de permutation : écart entre le classement de chaque groupe et le classement global
perm_bt <- function(lab, B = 499) {
  ok <- !is.na(lab)
  M0 <- M[ok, , drop = FALSE]
  lab <- factor(lab[ok])
  stat <- function(l) {
    th <- log(bt_mm(wmat(colSums(M0))))
    sum(vapply(levels(l), function(g) {
      s <- l == g
      sum(s) * sum((log(bt_mm(wmat(colSums(M0[s, , drop = FALSE])))) - th)^2)
    }, numeric(1)))
  }
  obs <- stat(lab)
  sim <- replicate(B, stat(sample(lab)))
  (1 + sum(sim >= obs)) / (B + 1)
}

bt_groupes <- function(var, niveaux, B = 200, min_n = 20) {
  g <- as.character(dfg[[var]])
  g[!g %in% niveaux] <- NA
  tn <- table(factor(g, niveaux))
  garde <- names(tn)[tn >= min_n]
  g[!g %in% garde] <- NA
  res <- lapply(garde, function(l)
    data.frame(groupe = l, n = sum(g == l, na.rm = TRUE), bt_boot(which(g == l), B)))
  list(res = do.call(rbind, res),
       p = if (length(garde) > 1) perm_bt(g) else NA_real_,
       ecartes = setdiff(niveaux, garde), n_tot = sum(!is.na(g)))
}

covariables <- list(
  statut    = list(lab = "Statut",                  coul = couleurs_statut),
  zone      = list(lab = "Lieu de résidence",       coul = couleurs_zone),
  milieu    = list(lab = "Milieu économique",       coul = couleurs_milieu),
  menage    = list(lab = "Profil du ménage",        coul = couleurs_menage),
  secteur2  = list(lab = "Secteur de l'établissement", coul = couleurs_secteur),
  boursier2 = list(lab = "Statut de boursier",      coul = couleurs_bours))
if (!is.null(cache)) {
  res_bt <- cache$res_bt
} else {
  set.seed(2027)
  res_bt <- lapply(names(covariables), function(v)
    bt_groupes(v, names(covariables[[v]]$coul)))
  names(res_bt) <- names(covariables)
  dir.create("resultats", showWarnings = FALSE)
  saveRDS(list(cle = cle_cache, bt_glob = bt_glob, res_bt = res_bt), fichier_cache)
}

verdict_bt <- function(var) {
  x <- res_bt[[var]]
  if (is.na(x$p)) return("Un seul groupe est assez nombreux pour être estimé : la comparaison n'est pas possible.")
  pp <- if (x$p < 0.001) "< 0,001" else paste0("= ", fmt_p(x$p))
  paste0("Le test de permutation (", length(unique(x$res$groupe)), " groupes, N = ", x$n_tot,
         ") donne p ", pp, " : ",
         if (x$p < 0.05) "les classements diffèrent de façon significative entre les groupes."
         else "les classements ne diffèrent pas de façon significative entre les groupes.",
         if (length(x$ecartes)) paste0(" Groupe(s) non estimé(s) faute d'effectif (moins de 20) : ",
                                       paste(x$ecartes, collapse = ", "), ".") else "")
}

# Les trois premières revendications de chaque groupe
top3 <- function(var) {
  r <- res_bt[[var]]$res
  paste0("Les trois revendications les plus urgentes sont, ",
         paste(vapply(unique(r$groupe), function(g) {
           s <- r[r$groupe == g, ]
           s <- s[order(s$rang), ][1:3, ]
           paste0(g, " : ", paste(min1(lib_court[s$code]), collapse = ", "))
         }, ""), collapse = " ; "), ".")
}

# Revendications dont le rang change d'au moins 3 places par rapport au classement global
ecarts_rang <- function(var, seuil = 3) {
  r <- res_bt[[var]]$res |>
    left_join(select(bt_glob, code, rang_glob = rang), by = "code") |>
    filter(abs(rang - rang_glob) >= seuil)
  if (!nrow(r)) return("Aucune revendication ne change de rang de plus de deux places par rapport au classement global.")
  paste0("Par rapport au classement global, les écarts de rang d'au moins trois places concernent ",
         paste0(min1(lib_court[r$code]), " (", r$groupe, " : rang ", r$rang,
                " contre ", r$rang_glob, ")", collapse = ", "), ".")
}
