# Tests sur données synthétiques, à exécuter depuis la racine du dépôt.
# Rscript PAST/tests/test_ponderation_spatiale.R
source("PAST/R/pollution_atmospherique/air_annual.R")
source("PAST/R/pollution_atmospherique/air_daily_monthly.R")
source("PAST/R/pollution_atmospherique/air_evolution.R")
source("PAST/R/sources_emission/distances_sources.R")

# Deux mailles, 10 et 30 ug/m3; IRIS couvrant une maille et demie.
jours <- seq(as.Date("2016-01-01"), as.Date("2016-12-31"), by = "day")
grille <- rast(nrows = 1, ncols = 2, nlyrs = length(jours),
               xmin = 700000, xmax = 702000,
               ymin = 6600000, ymax = 6601000, crs = "EPSG:2154")
values(grille) <- matrix(rep(c(10, 30), length(jours)), nrow = 2)
time(grille) <- jours
units(grille) <- rep("ug/m3", nlyr(grille))
iris_test <- st_as_sf(as.polygons(ext(700000, 701500, 6600000, 6601000),
                                 crs = crs(grille)))
iris_test$CODE_IRIS <- "000000001"
attendu <- (10 + 0.5 * 30) / 1.5

annuel <- past_air_annual(grille, iris_test, 2016, "PM25")
stopifnot(abs(annuel$concentration - attendu) < 0.01,
          abs(annuel$jours_depassement - 122) < 0.1,
          annuel$couverture_spatiale >= 0.99,
          annuel$code_iris == "000000001")
# Un raster annuel déjà agrégé doit donner la même moyenne spatiale,
# sans inventer des jours de dépassement.
raster_annuel <- grille[[1]]
units(raster_annuel) <- "ug/m3"
test_annuel <- past_air_annual_raster(raster_annuel, iris_test, 2016, "NO2")
stopifnot(abs(test_annuel$concentration - attendu) < 0.01,
          is.na(test_annuel$jours_depassement),
          test_annuel$mesure == "moyenne_annuelle_fournie")
sortie <- tempfile("past_test_")
res <- past_air_daily_monthly(grille, iris_test, 2016, "PM25", sortie)
stopifnot(length(res$fichiers_jour) == 12,
          all(file.exists(res$fichiers_jour)),
          all(abs(res$mensuel$concentration - attendu) < 0.01),
          sum(res$mensuel$n_jours_valides) == 366)
unlink(sortie, recursive = TRUE)

# Les saisons ne doivent pas être confondues dans le calcul d'évolution.
evol <- data.frame(code_iris = "000000001", annee = rep(2016:2017, 2),
                   polluant = "O3", mesure = "MDA8",
                   saison = rep(c("annee", "mai_octobre"), each = 2),
                   concentration = c(10, 20, 40, 50))
r <- past_air_evolution(evol, 2016, 2017)
stopifnot(nrow(r) == 2, setequal(r$evolution_pct, c(100, 25)))

# La route de classe 2 est plus proche que la classe 1;
# la classe 3, encore plus proche, doit être ignorée.
centre <- st_coordinates(st_centroid(st_geometry(iris_test)))[1, ]
ligne <- function(d) st_linestring(rbind(centre + c(d, -100),
                                          centre + c(d, 100)))
routes <- st_sf(importance = c("1", "2", "3"),
                geometry = st_sfc(ligne(800), ligne(100), ligne(10), crs = 2154))
icpe <- st_sf(geometry = st_sfc(st_point(centre + c(0, 450)), crs = 2154))
d <- past_distances_sources(iris_test, routes, icpe)
stopifnot(abs(d$distance_route_m - 100) < 1e-6,
          abs(d$distance_icpe_m - 450) < 1e-6)
message("Tests spatiaux et temporels réussis.")
