# Test simple : deux cellules de même surface, concentrations 10 et 30.
# À exécuter depuis la racine du dépôt avec R et les trois packages installés.
source("PAST/R/pollution_atmospherique/pm25_annual.R")

grille <- rast(nrows = 1, ncols = 2, xmin = 700000, xmax = 702000,
               ymin = 6600000, ymax = 6601000, crs = "EPSG:2154")
values(grille) <- c(10, 30)
# Le polygone couvre la totalité de la première cellule et la moitié de la seconde.
iris_test <- st_as_sf(as.polygons(ext(700000, 701500, 6600000, 6601000),
                                 crs = crs(grille)))
surface <- cellSize(grille, unit = "m")
resultat <- exact_extract(grille, iris_test, "weighted_mean",
                          weights = surface, progress = FALSE)
attendu <- (10 + 0.5 * 30) / 1.5
print(data.frame(observe = resultat, attendu = attendu))
# Tolérance de 0,01 µg/m³ pour la variation réelle de surface des cellules.
stopifnot(abs(resultat - attendu) < 0.01)
