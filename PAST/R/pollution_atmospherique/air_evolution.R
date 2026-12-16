# Adapté de Paumelle M., Deram A., Lanier C., Occelli F. (2026).
# https://doi.org/10.57745/CDXXH6 — Licence Apache-2.0 (voir LICENSE).
# Original : 1 Contamination levels of environmental media/Air pollution/scripts/pm25/3_pm25_trends.R
# Source complémentaire : scripts/pm10/3_pm10_trends.R
# Sources NO2 : scripts/no2/3a_no2_trends_daymean.R et 3b_no2_trends_daymax.R
# Modification PAST : 16/12/2026. Version à tester.

library(dplyr)

past_air_evolution <- function(donnees, periode1, periode2) {
  stopifnot(length(periode1) > 0, length(periode2) > 0,
            !anyDuplicated(periode1), !anyDuplicated(periode2),
            !length(intersect(periode1, periode2)),
            !anyDuplicated(donnees[c("code_iris", "annee", "polluant", "mesure", "saison")]),
            all(c(periode1, periode2) %in% donnees$annee))

  # Comparer les moyennes des deux périodes pour chaque IRIS.
  # Contrairement au script original, le pourcentage est calculé
  # après l'agrégation spatiale, et non pour chaque cellule.
  moyenne_periode <- function(annees, valeurs, periode) {
    if (!all(periode %in% annees)) return(NA_real_)
    mean(valeurs[match(periode, annees)])
  }

  donnees |>
    group_by(code_iris, polluant, mesure, saison) |>
    summarise(
      moyenne_p1 = moyenne_periode(annee, concentration, periode1),
      moyenne_p2 = moyenne_periode(annee, concentration, periode2),
      .groups = "drop"
    ) |>
    mutate(evolution_pct = if_else(moyenne_p1 > 0,
                       100 * (moyenne_p2 - moyenne_p1) / moyenne_p1,
                       NA_real_))
}
