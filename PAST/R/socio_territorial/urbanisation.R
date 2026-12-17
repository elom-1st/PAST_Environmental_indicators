# PAST : degré d'urbanisation INSEE, ramené à trois classes.
# Sources : https://www.insee.fr/fr/information/2114627
# https://www.insee.fr/fr/information/6439600
# https://www.insee.fr/fr/information/8571524
# La géographie de diffusion n'est pas le millésime de population.

past_codes_commune <- function(codes) {
  codes <- toupper(trimws(as.character(codes)))
  chiffres <- !is.na(codes) & grepl("^[0-9]{1,5}$", codes)
  codes[chiffres] <- paste0(strrep("0", 5L - nchar(codes[chiffres])),
                           codes[chiffres])
  codes[codes == ""] <- NA_character_
  codes
}

# classes : correspondance entre les codes du fichier et 1 (dense),
# 2 (intermédiaire), 3 (rurale), vérifiée dans le dictionnaire INSEE.
past_read_urbanisation <- function(fichier, id_col, classe_col, classes,
                                   feuille = 1, skip = 0) {
  tab <- readxl::read_excel(fichier, sheet = feuille, skip = skip,
                            col_types = "text")
  stopifnot(all(c(id_col, classe_col) %in% names(tab)))
  classes <- unlist(classes)
  stopifnot(!is.null(names(classes)), all(classes %in% 1:3))
  brut <- trimws(tab[[classe_col]])
  classe <- unname(classes[brut])
  if (any(is.na(classe) & !is.na(brut) & brut != ""))
    stop("Vérifier la correspondance des classes de densité.")

  data.frame(code_commune = past_codes_commune(tab[[id_col]]),
             urbanisation = as.integer(classe))
}

# Editions nommées par année des données de population, préalablement
# harmonisées à la géographie communale du référentiel IRIS de PAST.
past_urbanisation <- function(iris, editions, annees = 2013:2024,
                               id_col = "CODE_IRIS", commune_col = "INSEE_COM",
                               millesimes = c(2010L, 2018L, 2021L)) {
  stopifnot(all(c(id_col, commune_col) %in% names(iris)),
            !anyDuplicated(annees), !anyDuplicated(millesimes),
            min(annees) >= min(millesimes))
  codes <- as.character(iris[[id_col]])
  communes <- past_codes_commune(iris[[commune_col]])
  # Les arrondissements municipaux héritent de la classe de leur commune.
  # Les codes IRIS restent inchangés.
  communes[communes %in% 75101:75120] <- "75056"  # Paris
  communes[communes %in% 69381:69389] <- "69123"  # Lyon
  communes[communes %in% 13201:13216] <- "13055"  # Marseille
  stopifnot(!anyDuplicated(codes), !anyNA(codes), !anyNA(communes))

  millesimes <- sort(millesimes)
  grille_annee <- millesimes[findInterval(annees, millesimes)]
  resultat <- lapply(unique(grille_annee), function(millesime) {
    tab <- editions[[as.character(millesime)]]
    if (is.null(tab)) stop("Grille d'urbanisation manquante : ", millesime)
    stopifnot(all(c("code_commune", "urbanisation") %in% names(tab)))
    tab$code_commune <- past_codes_commune(tab$code_commune)
    stopifnot(!anyNA(tab$code_commune), !anyDuplicated(tab$code_commune),
              all(is.na(tab$urbanisation) | tab$urbanisation %in% 1:3))
    i <- match(communes, tab$code_commune)
    if (all(is.na(i))) stop("Aucune commune appariée : ", millesime)
    message("Urbanisation ", millesime, " : ",
            sum(is.na(tab$urbanisation[i])), " IRIS sans classe.")
    ans <- annees[grille_annee == millesime]
    data.frame(code_iris = rep(codes, times = length(ans)),
               annee = rep(ans, each = length(codes)),
               urbanisation_millesime = millesime,
               urbanisation = rep(tab$urbanisation[i], times = length(ans)))
  })
  do.call(rbind, resultat)
}
