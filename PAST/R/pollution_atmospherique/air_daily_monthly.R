# Adaptation PAST des traitements INERIS du projet MRC-PE.
# Paumelle M., Deram A., Lanier C., Occelli F. (2026).
# https://doi.org/10.57745/CDXXH6 — Licence Apache-2.0 (voir LICENSE).
# Extension journalière et mensuelle propre à PAST, 16/12/2026.
# Version à tester sur les fichiers INERIS.

library(terra)
library(sf)
library(exactextractr)

past_air_daily_monthly <- function(nc_path, iris_path, year, polluant,
                                   mesure = "daymean", id_col = "CODE_IRIS",
                                   variable = NULL, mda8_confirme = FALSE) {
  polluant <- match.arg(polluant, c("PM25", "PM10", "NO2", "O3", "PMCOARSE"))
  mesure <- match.arg(mesure, c("daymean", "daymax"))
  stopifnot(polluant %in% c("NO2", "O3") || mesure == "daymean")
  if (polluant == "O3" && mesure == "daymax") {
    if (!mda8_confirme) stop("Confirmer la définition MDA8 dans les métadonnées.")
    mesure <- "MDA8"
  }

  pollution <- if (inherits(nc_path, "SpatRaster")) nc_path else
    if (is.null(variable)) rast(nc_path) else rast(nc_path, subds = variable)
  iris <- st_read(iris_path, quiet = TRUE)
  jours <- seq(as.Date(paste0(year, "-01-01")),
               as.Date(paste0(year, "-12-31")), by = "day")
  stopifnot(identical(as.Date(time(pollution)), jours),
            nzchar(crs(pollution)), !is.na(st_crs(iris)),
            id_col %in% names(iris), !anyNA(iris[[id_col]]),
            !anyDuplicated(iris[[id_col]]), all(st_is_valid(iris)))
  unite <- unique(terra::units(pollution))
  unite_standard <- gsub("[[:space:]^]", "", chartr("µμ", "uu", unite))
  stopifnot(length(unite_standard) == 1,
            unite_standard %in% c("ug/m3", "ugm-3", "ug/m³", "ugm−3"))

  iris <- st_transform(iris, crs(pollution))
  surface_cellule <- cellSize(pollution[[1]], unit = "m")
  surface_iris <- as.numeric(st_area(st_transform(iris, 3035)))

  # Traiter un mois à la fois pour limiter la mémoire utilisée.
  # Les moyennes journalières sont pondérées par la surface renseignée.
  mensuel <- vector("list", 12)
  journalier <- vector("list", 12)

  for (mois in 1:12) {
    indice <- which(as.integer(format(jours, "%m")) == mois)
    raster_mois <- pollution[[indice]]
    raster_mois <- ifel(raster_mois < 0, NA, raster_mois)
    noms <- paste0("j", seq_along(indice))
    names(raster_mois) <- noms

    concentrations <- as.matrix(exact_extract(
      raster_mois, iris, "weighted_mean", weights = surface_cellule,
      force_df = TRUE, progress = FALSE))
    surfaces <- as.matrix(exact_extract(
      ifel(is.na(raster_mois), 0, 1), iris, "weighted_sum",
      weights = surface_cellule, force_df = TRUE, progress = FALSE))
    concentrations[!is.finite(concentrations)] <- NA_real_
    surfaces[!is.finite(surfaces)] <- 0
    couverture <- surfaces / surface_iris

    journalier[[mois]] <- data.frame(
      code_iris = rep(as.character(iris[[id_col]]), times = length(indice)),
      date = rep(jours[indice], each = nrow(iris)),
      polluant = polluant, mesure = mesure,
      concentration = as.vector(concentrations),
      valid_area_fraction = as.vector(couverture),
      unite = "ug/m3")

    # Pas d'imputation : la moyenne mensuelle nécessite une valeur
    # pour chaque jour. La couverture minimale permet de repérer
    # les mois où une partie de l'IRIS est mal renseignée.
    mensuel[[mois]] <- data.frame(
      code_iris = as.character(iris[[id_col]]),
      year = year, mois = mois, polluant = polluant, mesure = mesure,
      concentration = rowMeans(concentrations),
      jours_valides = rowSums(!is.na(concentrations)),
      couverture_min = apply(couverture, 1, min),
      unite = "ug/m3")
  }

  list(journalier = do.call(rbind, journalier),
       mensuel = do.call(rbind, mensuel))
}
