# PAST : distances aux sources routières et industrielles.
# Sélection routière inspirée de Paumelle et al. (2026), projet MRC-PE.
# https://doi.org/10.57745/CDXXH6 — Licence Apache-2.0 (voir LICENSE).
# Le calcul des distances est une extension propre à PAST.
# Version du 16/12/2026, à tester.

library(sf)

past_distances_sources <- function(iris, routes, industries,
                                   id_col = "CODE_IRIS",
                                   importance_col = "importance") {
  # Les trois couches sont des objets sf. Les industries doivent avoir
  # été sélectionnées dans l'IREP pour l'année et les rejets retenus.
  stopifnot(id_col %in% names(iris), !anyNA(iris[[id_col]]),
            !anyDuplicated(iris[[id_col]]),
            importance_col %in% names(routes),
            all(st_is_valid(iris)), !any(st_is_empty(iris)))

  # Lambert-93 pour calculer des distances en mètres en France métropolitaine.
  iris <- st_transform(iris, 2154)
  routes <- st_transform(routes, 2154)
  industries <- st_transform(industries, 2154)

  # Garder les axes structurants de la BD TOPO, pas les routes locales.
  routes <- routes[which(as.character(routes[[importance_col]]) %in% c("1", "2")), ]
  stopifnot(all(st_geometry_type(routes) %in% c("LINESTRING", "MULTILINESTRING")),
            all(st_geometry_type(industries) %in% c("POINT")),
            nrow(routes) > 0, nrow(industries) > 0,
            !any(st_is_empty(routes)), !any(st_is_empty(industries)))

  # Mesurer depuis le centroïde géométrique de chaque IRIS.
  # Rechercher sur le réseau entier : une source peut être hors de l'IRIS.
  centres <- st_centroid(st_geometry(iris))
  distance_min <- function(sources) {
    proche <- st_nearest_feature(centres, sources)
    as.numeric(st_distance(centres, st_geometry(sources)[proche],
                           by_element = TRUE))
  }

  data.frame(code_iris = as.character(iris[[id_col]]),
             distance_route_m = distance_min(routes),
             distance_industrie_m = distance_min(industries))
}
