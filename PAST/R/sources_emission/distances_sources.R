# PAST : distances aux sources routières et industrielles.
# Sélection routière inspirée de Paumelle et al. (2026), projet MRC-PE.
# https://doi.org/10.57745/CDXXH6 — Licence Apache-2.0 (voir LICENSE).
# Le calcul des distances est une extension propre à PAST.
# Source ICPE : https://www.georisques.gouv.fr/donnees/bases-de-donnees/installations-industrielles
# Version du 16/12/2026, à tester.

library(sf)

# Préparer les ICPE à partir du fichier national Géorisques.
# Utiliser un millésime unique incluant les sites en fonctionnement
# et en cessation, sans sélectionner un secteur ou un polluant.
past_prepare_icpe <- function(icpe, statut_col = NULL, statuts_retenus = NULL,
                              cessation_col = NULL, format_date = "%Y-%m-%d",
                              debut_etude = 2013) {
  # Si le fichier comprend d'autres statuts, indiquer les libellés
  # correspondant aux sites en fonctionnement ou en cessation.
  if (!is.null(statut_col)) {
    stopifnot(statut_col %in% names(icpe), length(statuts_retenus) > 0)
    icpe <- icpe[icpe[[statut_col]] %in% statuts_retenus, ]
  }

  # Exclure les fermetures connues avant 2013. Si la date est inconnue,
  # conserver le site plutôt que supposer qu'il a fermé avant l'étude.
  if (!is.null(cessation_col)) {
    stopifnot(cessation_col %in% names(icpe))
    dates <- trimws(as.character(icpe[[cessation_col]]))
    dates[dates == ""] <- NA_character_
    cessation <- as.Date(dates, format = format_date)
    if (any(is.na(cessation) & !is.na(dates)))
      stop("Vérifier le format des dates de cessation.")
    avant_etude <- !is.na(cessation) &
      cessation < as.Date(paste0(debut_etude, "-01-01"))
    message("ICPE exclues pour fermeture avant ", debut_etude, " : ",
            sum(avant_etude))
    icpe <- icpe[!avant_etude, ]
  } else {
    warning("Date de cessation non renseignée : impossible d'exclure les fermetures antérieures à l'étude.")
  }

  # Les sites sans coordonnées ne permettent pas de calculer une distance.
  sans_coordonnees <- st_is_empty(icpe)
  message("ICPE sans coordonnées exclues : ", sum(sans_coordonnees))
  icpe[!sans_coordonnees, ]
}

past_distances_sources <- function(iris, routes, industries,
                                   id_col = "CODE_IRIS",
                                   importance_col = "importance") {
  # Les trois couches sont des objets sf. Préparer les ICPE avec
  # past_prepare_icpe() avant de calculer les distances.
  stopifnot(id_col %in% names(iris), !anyNA(iris[[id_col]]),
            !anyDuplicated(iris[[id_col]]),
            importance_col %in% names(routes),
            all(st_is_valid(iris)), !any(st_is_empty(iris)))

  # Lambert-93 pour calculer des distances en mètres en France métropolitaine.
  iris <- st_transform(iris, 2154)
  routes <- st_transform(routes, 2154)
  industries <- st_transform(industries, 2154)

  # Regrouper les classes d'importance 1 et 2 : la distance minimale
  # est retenue sans donner la priorité à l'une des deux classes.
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
             distance_icpe_m = distance_min(industries))
}
