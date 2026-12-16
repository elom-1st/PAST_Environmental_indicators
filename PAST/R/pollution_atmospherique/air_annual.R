# Adapté du projet MRC-PE : Paumelle M., Deram A., Lanier C., Occelli F. (2026).
# https://doi.org/10.57745/CDXXH6 — Licence Apache-2.0 (voir LICENSE).
# Script original : 1 Contamination levels of environmental media/Air pollution/scripts/pm25/1_pm25_means.R
# Sources complémentaires : scripts/pm25/2_pm25_exceedance_days.R,
# scripts/pm10/1_pm10_means.R et scripts/pm10/2_pm10_exceedance_days.R
# Sources NO2 : scripts/no2/1a, 1b, 2a et 2b (moyennes et dépassements).
# Modification PAST : 16/12/2026. Version à tester.

library(terra)
library(sf)
library(exactextractr)

past_air_annual <- function(nc_path, iris_path, year, polluant,
                            mesure = c("daymean", "daymax"),
                            id_col = "CODE_IRIS", variable = NULL, seuil = NULL) {
  polluant <- match.arg(polluant, c("PM25", "PM10", "NO2"))
  mesure <- match.arg(mesure)
  stopifnot(polluant == "NO2" || mesure == "daymean")
  if (is.null(seuil)) seuil <- c(PM25 = 15, PM10 = 45, NO2 = 25)[[polluant]]
  # Pour NO2 daymax, 25 est un seuil descriptif repris de Paumelle,
  # et non une recommandation OMS pour le maximum journalier.

  pollution <- if (is.null(variable)) rast(nc_path) else rast(nc_path, subds = variable)
  iris <- st_read(iris_path, quiet = TRUE)

  # Vérifier que le fichier contient bien tous les jours de l'année.
  jours <- seq(as.Date(paste0(year, "-01-01")),
               as.Date(paste0(year, "-12-31")), by = "day")
  stopifnot(identical(as.Date(time(pollution)), jours),
            nzchar(crs(pollution)), !is.na(st_crs(iris)),
            id_col %in% names(iris), !anyNA(iris[[id_col]]),
            !anyDuplicated(iris[[id_col]]), all(st_is_valid(iris)))
  unite <- unique(terra::units(pollution))
  stopifnot(length(unite) == 1, !is.na(unite), nzchar(unite))

  # Le seuil est exprimé en µg/m³ : ne pas comparer des unités différentes.
  unite_standard <- gsub("[[:space:]^]", "", chartr("µμ", "uu", unite))
  stopifnot(unite_standard %in% c("ug/m3", "ugm-3", "ug/m³", "ugm−3"),
            length(seuil) == 1, is.finite(seuil), seuil >= 0)

  # Garder la grille INERIS d'origine : affiner la grille ne crée pas
  # d'information supplémentaire sur la pollution.
  iris <- st_transform(iris, crs(pollution))

  # Une cellule est retenue si toutes ses concentrations journalières
  # sont disponibles et non négatives (règle provisoire, sans imputation).
  pollution <- ifel(pollution < 0, NA, pollution)
  moyenne_annuelle <- mean(pollution, na.rm = FALSE)

  # Compter les jours de dépassement dans chaque cellule, avant
  # l'agrégation spatiale, comme dans la méthode de Paumelle.
  jours_depassement <- sum(pollution > seuil, na.rm = FALSE)

  # Pondérer chaque cellule par la surface qu'elle occupe dans l'IRIS.
  surface_cellule <- cellSize(moyenne_annuelle, unit = "m")
  concentration <- exact_extract(moyenne_annuelle, iris, "weighted_mean",
                        weights = surface_cellule, progress = FALSE)
  depassements <- exact_extract(jours_depassement, iris, "weighted_mean",
                                weights = surface_cellule, progress = FALSE)
  surface_valide <- exact_extract(ifel(is.na(moyenne_annuelle), NA, 1),
                                  iris, "weighted_sum",
                                  weights = surface_cellule, progress = FALSE)
  surface_iris <- as.numeric(st_area(st_transform(iris, 3035)))

  # Une ligne par IRIS, année, polluant et type de mesure.
  data.frame(code_iris = as.character(iris[[id_col]]), year = year,
             polluant = polluant, mesure = mesure, concentration = concentration,
             source_unit = unite,
             jours_depassement = depassements, seuil_ug_m3 = seuil,
             valid_area_fraction = surface_valide / surface_iris)
}
