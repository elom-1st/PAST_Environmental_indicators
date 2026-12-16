# PAST : estimation des PMcoarse (fraction PM2.5–10).
# Extension propre à PAST des traitements INERIS de Paumelle et al. (2026).
# https://doi.org/10.57745/CDXXH6 — Licence Apache-2.0 (voir LICENSE).
# Version à tester sur données réelles.

library(terra)

past_pmcoarse <- function(pm10_path, pm25_path, annee,
                          variable_pm10 = NULL, variable_pm25 = NULL) {
  pm10 <- if (is.null(variable_pm10)) rast(pm10_path) else rast(pm10_path, subds = variable_pm10)
  pm25 <- if (is.null(variable_pm25)) rast(pm25_path) else rast(pm25_path, subds = variable_pm25)

  # Soustraire uniquement des concentrations sur la même grille,
  # pour les mêmes journées et dans la même unité.
  jours <- seq(as.Date(paste0(annee, "-01-01")),
               as.Date(paste0(annee, "-12-31")), by = "day")
  stopifnot(nzchar(crs(pm10)), nzchar(crs(pm25)),
            compareGeom(pm10, pm25, lyrs = TRUE),
            identical(as.Date(time(pm10)), jours),
            identical(as.Date(time(pm25)), jours))
  unite_ok <- function(r) {
    u <- gsub("[[:space:]^]", "", chartr("µμ", "uu", unique(terra::units(r))))
    length(u) == 1 && u %in% c("ug/m3", "ugm-3", "ug/m³", "ugm−3")
  }
  stopifnot(unite_ok(pm10), unite_ok(pm25))

  # Les différences négatives signalent une incohérence entre les
  # estimations des deux fractions. Ne pas les remplacer par zéro.
  difference <- pm10 - pm25
  incoherent <- pm10 < 0 | pm25 < 0 | difference < 0
  pmcoarse <- ifel(incoherent, NA, difference)
  time(pmcoarse) <- jours
  units(pmcoarse) <- rep("ug/m3", nlyr(pmcoarse))

  # Conserver un bilan des différences négatives avant exclusion.
  negatives <- global(difference < 0, "sum", na.rm = TRUE)[, 1]
  list(raster = pmcoarse,
       controle = data.frame(date = jours, cellules_difference_negative = negatives))
}
