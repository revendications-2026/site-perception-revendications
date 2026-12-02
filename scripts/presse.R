# ============================================================================
# PRESSE.R : apparence commune des tableaux et des graphiques (direction « Presse »).
# Ne change aucun calcul : seulement les polices, les filets et les fonds.
# Chargé par scripts/commun.R et par les pages d'annexe qui ne chargent pas commun.R.
# ============================================================================
library(flextable)
library(ggplot2)

presse <- list(creme = "#f6f1e7", encre = "#1b1a17", gris = "#555555",
               pointille = "#aaaaaa", rouge = "#b3261e")

# Tableaux : pas de fond, filet épais sous l'en-tête, filets fins entre les lignes
theme_presse <- function(x) {
  x <- border_remove(x)
  x <- bg(x, bg = "transparent", part = "all")
  x <- color(x, color = presse$encre, part = "all")
  x <- bold(x, part = "header")
  x <- hline_top(x, part = "header", border = officer::fp_border(color = presse$encre, width = 1))
  x <- hline_bottom(x, part = "header", border = officer::fp_border(color = presse$encre, width = 2))
  x <- hline(x, part = "body", border = officer::fp_border(color = presse$pointille, width = 0.5))
  x <- hline_bottom(x, part = "body", border = officer::fp_border(color = presse$encre, width = 1))
  x
}
set_flextable_defaults(font.family = "Inter", font.color = presse$encre, font.size = 10,
                       padding = 3, big.mark = " ", decimal.mark = ",",
                       background.color = "transparent", border.color = presse$encre,
                       theme_fun = theme_presse)

# Graphiques : fond crème (celui de la page), texte en encre, axes discrets
theme_set(theme_minimal(base_size = 12, base_family = "Inter") +
            theme(text = element_text(colour = presse$encre),
                  axis.text = element_text(colour = presse$gris, size = rel(0.85)),
                  panel.grid.minor = element_blank(),
                  panel.grid.major = element_line(colour = "#ddd5c5", linewidth = 0.3),
                  plot.background = element_rect(fill = presse$creme, colour = NA),
                  legend.background = element_rect(fill = presse$creme, colour = NA),
                  strip.text = element_text(face = "bold", colour = presse$encre),
                  plot.title.position = "plot"))
