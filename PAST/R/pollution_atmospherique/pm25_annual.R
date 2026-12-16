# Adapté du projet MRC-PE : Paumelle M., Deram A., Lanier C., Occelli F. (2026).
# https://doi.org/10.57745/CDXXH6 — Licence Apache-2.0 (voir LICENSE).
# Script original : 1 Contamination levels of environmental media/Air pollution/scripts/pm25/1_pm25_means.R
# Modification PAST : 16/12/2026. Version à tester.

library(terra)
library(sf)
library(exactextractr)

past_pm25_annual <- function(nc_path, iris_path, year, id_col = "CODE_IRIS",
                            variable = NULL) {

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

  # Garder la grille INERIS d'origine : affiner la grille ne crée pas
  # d'information supplémentaire sur la pollution.
  iris <- st_transform(iris, crs(pollution))

  # Une cellule est retenue si toutes ses concentrations journalières
  # sont disponibles et non négatives (règle provisoire, sans imputation).
  pollution[pollution < 0] <- NA
  moyenne_annuelle <- mean(pollution, na.rm = FALSE)

  # Pondérer chaque cellule par la surface qu'elle occupe dans l'IRIS.
  surface_cellule <- cellSize(moyenne_annuelle, unit = "m")
  pm25 <- exact_extract(moyenne_annuelle, iris, "weighted_mean",
                        weights = surface_cellule, progress = FALSE)
  surface_valide <- exact_extract(ifel(is.na(moyenne_annuelle), NA, 1),
                                  iris, "weighted_sum",
                                  weights = surface_cellule, progress = FALSE)
  surface_iris <- as.numeric(st_area(st_transform(iris, 3035)))

  # Une ligne par IRIS et par année, avec la part de surface renseignée.
  data.frame(code_iris = as.character(iris[[id_col]]), year = year,
             pm25 = pm25, source_unit = unite,
             valid_area_fraction = surface_valide / surface_iris)
}
