# PAST : température moyenne ambiante par IRIS, jour, mois et année.
# Source : Météo-France, données SIM quotidiennes (Licence Ouverte 2.0).
# https://www.data.gouv.fr/datasets/donnees-changement-climatique-sim-quotidienne
# Extension PAST, inspirée de la logique d'agrégation de MRC-PE.
# Paumelle et al. (2026), https://doi.org/10.57745/CDXXH6.
# Version du 16/12/2026 : à tester sur les fichiers sources.

library(sf)
library(data.table)

past_temperature_safran <- function(fichier, iris, annee, dossier_sortie,
                                    facteur_temperature,
                                    facteur_coordonnees,
                                    crs_grille,
                                    id_col = "CODE_IRIS",
                                    temperature_col = "T",
                                    format_date = "%Y%m%d",
                                    couverture_min = 0.99) {
  iris <- if (inherits(iris, "sf")) iris else st_read(iris, quiet = TRUE)
  # Les facteurs convertissent les valeurs du fichier en °C et en mètres.
  # Vérifier le dictionnaire du millésime avant de renseigner ces paramètres.
  # Les coordonnées doivent désigner le centre des mailles carrées de 8 km
  # dans leur projection d'origine (Lambert II étendu pour le format historique).
  stopifnot(id_col %in% names(iris), !anyNA(iris[[id_col]]),
            !anyDuplicated(iris[[id_col]]), !is.na(st_crs(iris)),
            all(st_is_valid(iris)), !any(st_is_empty(iris)),
            facteur_temperature > 0, facteur_coordonnees > 0,
            couverture_min > 0, couverture_min <= 1)

  meteo <- fread(fichier, select = c("LAMBX", "LAMBY", "DATE", temperature_col),
                 colClasses = list(character = "DATE"))
  setnames(meteo, c("LAMBX", "LAMBY", "DATE", temperature_col),
           c("x", "y", "date", "temperature"))
  meteo[, date := as.IDate(date, format = format_date)]
  stopifnot(!anyNA(meteo$date), is.numeric(meteo$x), is.numeric(meteo$y),
            is.numeric(meteo$temperature))
  jours <- as.IDate(seq(as.Date(paste0(annee, "-01-01")),
                        as.Date(paste0(annee, "-12-31")), by = "day"))
  meteo <- meteo[date %in% jours]
  stopifnot(nrow(meteo) > 0, setequal(meteo$date, jours),
            all(is.finite(meteo$x)), all(is.finite(meteo$y)),
            !anyDuplicated(meteo, by = c("x", "y", "date")))
  meteo[, temperature := temperature * facteur_temperature]
  # Les températures négatives sont normales. Une valeur manifestement
  # aberrante déclenche un contrôle de l'unité ou des codes manquants.
  if (any(abs(meteo$temperature) > 60, na.rm = TRUE))
    stop("Vérifier l'unité de température et les codes de valeurs manquantes.")

  # Reconstituer les mailles natives à partir des centres documentés.
  # Vérifier que les coordonnées suivent bien une grille régulière de 8 km.
  mailles <- unique(meteo[, .(x, y)])
  xx <- mailles$x * facteur_coordonnees
  yy <- mailles$y * facteur_coordonnees
  regulier <- function(z) all(abs((z - min(z)) / 8000 -
                                  round((z - min(z)) / 8000)) < 1e-6)
  stopifnot(regulier(xx), regulier(yy))
  carre <- function(x, y) {
    st_polygon(list(cbind(x + c(-4000, 4000, 4000, -4000, -4000),
                         y + c(-4000, -4000, 4000, 4000, -4000))))
  }
  grille <- st_sf(as.data.frame(mailles),
                  geometry = st_sfc(Map(carre, xx, yy), crs = crs_grille))
  grille <- st_transform(grille, 3035)
  zones <- st_transform(iris[, id_col, drop = FALSE], 3035)
  names(zones)[names(zones) == id_col] <- "code_iris"
  zones$code_iris <- as.character(zones$code_iris)
  zones$aire_iris <- as.numeric(st_area(zones))
  stopifnot(all(zones$aire_iris > 0))

  # Pondération par surface de maille intersectant chaque IRIS.
  intersections <- suppressWarnings(st_intersection(zones, grille))
  intersections$poids <- as.numeric(st_area(intersections)) /
                         intersections$aire_iris
  poids <- as.data.table(st_drop_geometry(intersections))[
    poids > 0, .(code_iris, x, y, poids)]
  stopifnot(nrow(poids) > 0,
            all(poids[, sum(poids), by = code_iris]$V1 <= 1.001))
  identifiants <- zones$code_iris

  # Traiter mois par mois pour éviter de conserver tous les IRIS-jours
  # de France métropolitaine en mémoire.
  dir.create(dossier_sortie, recursive = TRUE, showWarnings = FALSE)
  mensuel <- vector("list", 12)
  for (m in 1:12) {
    jours_mois <- jours[format(jours, "%m") == sprintf("%02d", m)]
    valeurs <- merge(poids, meteo[date %in% jours_mois],
                     by = c("x", "y"), allow.cartesian = TRUE)
    quotidien <- valeurs[, .(
      couverture_spatiale = sum(poids[!is.na(temperature)]),
      numerateur = sum(poids * temperature, na.rm = TRUE)
    ), by = .(code_iris, date)]

    # Conserver aussi les IRIS et jours non couverts.
    quotidien <- merge(CJ(code_iris = identifiants, date = jours_mois),
                       quotidien, by = c("code_iris", "date"), all.x = TRUE)
    quotidien[is.na(couverture_spatiale), couverture_spatiale := 0]
    quotidien[, temperature_c := fifelse(couverture_spatiale >= couverture_min,
                                         numerateur / couverture_spatiale, NA_real_)]
    quotidien[, numerateur := NULL]
    quotidien[, unite := "degC"]
    fwrite(quotidien, file.path(dossier_sortie,
           sprintf("temperature_jour_%d_%02d.csv.gz", annee, m)))

    # Une moyenne temporelle n'est calculée que si tous les jours sont valides.
    mensuel[[m]] <- quotidien[, .(
      annee = annee, mois = m, n_jours = .N,
      n_jours_valides = sum(!is.na(temperature_c)),
      couverture_min = min(couverture_spatiale),
      unite = "degC",
      temperature_c = if (anyNA(temperature_c)) NA_real_ else mean(temperature_c)
    ), by = code_iris]
  }

  mois <- rbindlist(mensuel)
  annuel <- mois[, .(
    n_jours = sum(n_jours),
    n_jours_valides = sum(n_jours_valides),
    couverture_min = min(couverture_min),
    unite = "degC",
    temperature_c = if (anyNA(temperature_c)) NA_real_ else
      weighted.mean(temperature_c, n_jours)
  ), by = .(code_iris, annee)]
  fwrite(mois, file.path(dossier_sortie,
                         sprintf("temperature_mois_%d.csv.gz", annee)))
  fwrite(annuel, file.path(dossier_sortie,
                           sprintf("temperature_annee_%d.csv.gz", annee)))
  invisible(list(mensuel = mois, annuel = annuel))
}
