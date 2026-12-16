# Adapté du projet MRC-PE : Paumelle M., Deram A., Lanier C., Occelli F. (2026).
# https://doi.org/10.57745/CDXXH6 — Licence Apache-2.0 (voir LICENSE).
# Script original : 1 Contamination levels of environmental media/Air pollution/scripts/pm25/1_pm25_means.R
# Sources complémentaires : scripts/pm25/2_pm25_exceedance_days.R,
# scripts/pm10/1_pm10_means.R et scripts/pm10/2_pm10_exceedance_days.R
# Sources NO2 : scripts/no2/1a, 1b, 2a et 2b (moyennes et dépassements).
# Sources O3 : scripts/o3/full_year/1a, 1b, 2b et may_october/1b.
# Modification PAST : 16/12/2026. Version à tester.

library(terra)
library(sf)
library(exactextractr)

past_air_annual <- function(nc_path, iris_path, annee, polluant,
                            mesure = c("daymean", "daymax"),
                            id_col = "CODE_IRIS", variable = NULL, seuil = NULL,
                            saison = c("annee", "mai_octobre"), mda8_confirme = FALSE,
                            couverture_min = 0.99) {
  polluant <- match.arg(polluant, c("PM25", "PM10", "NO2", "O3", "PMCOARSE"))
  mesure <- match.arg(mesure)
  saison <- match.arg(saison)
  stopifnot(polluant %in% c("NO2", "O3") || mesure == "daymean",
            saison == "annee" || polluant == "O3")
  if (polluant == "O3" && mesure == "daymax" && !mda8_confirme)
    stop("Confirmer dans les métadonnées que daymax correspond au MDA8.")
  if (is.null(seuil)) seuil <- if (polluant == "O3") {
    if (mesure == "daymax" && saison == "annee") 100 else NA_real_
  } else c(PM25 = 15, PM10 = 45, NO2 = 25, PMCOARSE = NA_real_)[[polluant]]
  if (polluant == "O3" && (mesure == "daymean" || saison != "annee")) seuil <- NA_real_
  # Pour NO2 daymax, 25 est un seuil descriptif repris de Paumelle,
  # et non une recommandation OMS pour le maximum journalier.

  pollution <- if (inherits(nc_path, "SpatRaster")) nc_path else
    if (is.null(variable)) rast(nc_path) else rast(nc_path, subds = variable)
  iris <- if (inherits(iris_path, "sf")) iris_path else st_read(iris_path, quiet = TRUE)

  # Vérifier que le fichier contient bien tous les jours de l'année.
  jours <- seq(as.Date(paste0(annee, "-01-01")),
               as.Date(paste0(annee, "-12-31")), by = "day")
  stopifnot(identical(as.Date(time(pollution)), jours),
            nzchar(crs(pollution)), !is.na(st_crs(iris)),
            id_col %in% names(iris), !anyNA(iris[[id_col]]),
            !anyDuplicated(iris[[id_col]]), all(st_is_valid(iris)), !any(st_is_empty(iris)),
            couverture_min > 0, couverture_min <= 1)
  unite <- unique(terra::units(pollution))
  stopifnot(length(unite) == 1, !is.na(unite), nzchar(unite))

  # Le seuil est exprimé en µg/m³ : ne pas comparer des unités différentes.
  unite_standard <- gsub("[[:space:]^]", "", chartr("µμ", "uu", unite))
  stopifnot(unite_standard %in% c("ug/m3", "ugm-3", "ug/m³", "ugm−3"),
            length(seuil) == 1, is.na(seuil) || (is.finite(seuil) && seuil >= 0))

  # Pour O3, calculer aussi la moyenne de mai à octobre si demandée.
  if (saison == "mai_octobre")
    pollution <- pollution[[which(format(jours, "%m") %in% sprintf("%02d", 5:10))]]

  # Garder la grille INERIS d'origine : affiner la grille ne crée pas
  # d'information supplémentaire sur la pollution.
  iris <- st_transform(iris, crs(pollution))

  # Une cellule est retenue si toutes ses concentrations journalières
  # sont disponibles et non négatives (règle provisoire, sans imputation).
  pollution <- ifel(pollution < 0, NA, pollution)
  moyenne_annuelle <- mean(pollution, na.rm = FALSE)

  # Compter les jours de dépassement dans chaque cellule, avant
  # l'agrégation spatiale, comme dans la méthode de Paumelle.
  if (!is.na(seuil)) jours_depassement <- sum(pollution > seuil, na.rm = FALSE)

  # Pondérer chaque cellule par la surface qu'elle occupe dans l'IRIS.
  surface_cellule <- cellSize(moyenne_annuelle, unit = "m")
  concentration <- exact_extract(moyenne_annuelle, iris, "weighted_mean",
                        weights = surface_cellule, progress = FALSE)
  depassements <- if (is.na(seuil)) rep(NA_real_, nrow(iris)) else
    exact_extract(jours_depassement, iris, "weighted_mean",
                  weights = surface_cellule, progress = FALSE)
  surface_valide <- exact_extract(ifel(is.na(moyenne_annuelle), 0, 1),
                                  iris, "weighted_sum",
                                  weights = surface_cellule, progress = FALSE)
  surface_iris <- as.numeric(st_area(st_transform(iris, 3035)))

  stopifnot(all(is.finite(surface_iris)), all(surface_iris > 0))
  surface_valide[!is.finite(surface_valide)] <- 0
  couverture <- surface_valide / surface_iris
  concentration[!is.finite(concentration) | couverture < couverture_min] <- NA_real_
  depassements[!is.finite(depassements) | couverture < couverture_min] <- NA_real_

  # Une ligne par IRIS, année, polluant, mesure et saison.
  data.frame(code_iris = as.character(iris[[id_col]]), annee = annee,
             polluant = polluant, mesure = if (polluant == "O3" && mesure == "daymax") "MDA8" else mesure,
             saison = saison, concentration = concentration,
             unite = "ug/m3", unite_source = unite,
             jours_depassement = depassements, seuil_ug_m3 = seuil,
             couverture_spatiale = couverture)
}

# Test spatial à partir d'une moyenne annuelle déjà calculée par INERIS.
# Ce raster ne permet ni de calculer des dépassements, ni de reconstruire les jours.
past_air_annual_raster <- function(nc_path, iris_path, annee, polluant,
                                   id_col = "CODE_IRIS", variable = NULL,
                                   couverture_min = 0.99) {
  pollution <- if (inherits(nc_path, "SpatRaster")) nc_path else
    if (is.null(variable)) rast(nc_path) else rast(nc_path, subds = variable)
  iris <- if (inherits(iris_path, "sf")) iris_path else st_read(iris_path, quiet = TRUE)
  if (nlyr(pollution) != 1L)
    stop("Sélectionner la variable de moyenne annuelle : une seule couche attendue.")
  stopifnot(nzchar(crs(pollution)), !is.na(st_crs(iris)),
            id_col %in% names(iris), !anyNA(iris[[id_col]]),
            !anyDuplicated(iris[[id_col]]), all(st_is_valid(iris)),
            !any(st_is_empty(iris)), couverture_min > 0, couverture_min <= 1)

  unite <- unique(terra::units(pollution))
  unite_standard <- gsub("[[:space:]^.]","", chartr("µμ", "uu", unite))
  if (length(unite_standard) != 1L ||
      !unite_standard %in% c("ug/m3", "ugm-3", "ug/m³", "ugm−3"))
    stop("Vérifier l'unité NetCDF (µg/m³ attendus) : ", paste(unite, collapse = ", "))

  # Garder les mailles natives et pondérer par leur surface dans l'IRIS.
  iris <- st_transform(iris, crs(pollution))
  pollution <- ifel(pollution < 0, NA, pollution)
  surface_cellule <- cellSize(pollution, unit = "m")
  concentration <- exact_extract(pollution, iris, "weighted_mean",
                                   weights = surface_cellule, progress = FALSE)
  surface_valide <- exact_extract(ifel(is.na(pollution), 0, 1), iris,
                                   "weighted_sum", weights = surface_cellule,
                                   progress = FALSE)
  surface_iris <- as.numeric(st_area(st_transform(iris, 3035)))
  stopifnot(all(is.finite(surface_iris)), all(surface_iris > 0))
  surface_valide[!is.finite(surface_valide)] <- 0
  couverture <- surface_valide / surface_iris
  concentration[!is.finite(concentration) | couverture < couverture_min] <- NA_real_

  data.frame(code_iris = as.character(iris[[id_col]]), annee = annee,
             polluant = polluant, mesure = "moyenne_annuelle_fournie",
             saison = "annee", concentration = concentration,
             unite = "ug/m3", unite_source = unite,
             jours_depassement = NA_real_, seuil_ug_m3 = NA_real_,
             couverture_spatiale = couverture)
}
