# PAST : intégrer les EDI IRIS de MapInMed (2011, 2015, 2017, 2021).
# Le module ne modifie pas les scores ni les quintiles nationaux du producteur.
# Harmoniser les référentiels géographiques avant l'appariement.

# Les codes IRIS restent du texte, y compris les codes corses.
past_codes_iris <- function(codes) {
  codes <- toupper(trimws(as.character(codes)))
  chiffres <- !is.na(codes) & grepl("^[0-9]{1,9}$", codes)
  codes[chiffres] <- paste0(strrep("0", 9L - nchar(codes[chiffres])),
                           codes[chiffres])
  codes[codes == ""] <- NA_character_
  codes
}

# Lire une édition Excel ; les noms de colonnes seront renseignés dans le fichier de configuration.
past_read_edi <- function(fichier, id_col, score_col, quintile_col, feuille = 1) {
  edi <- readxl::read_excel(fichier, sheet = feuille, col_types = "text")
  stopifnot(all(c(id_col, score_col, quintile_col) %in% names(edi)))

  score_txt <- trimws(edi[[score_col]])
  quintile_txt <- toupper(trimws(edi[[quintile_col]]))
  score <- as.numeric(sub(",", ".", score_txt, fixed = TRUE))
  quintile <- as.numeric(sub("^Q", "", quintile_txt))

  # Ne pas confondre une erreur de lecture et une donnée manquante.
  if (any(is.na(score) & !is.na(score_txt) & score_txt != "") ||
      any(is.na(quintile) & !is.na(quintile_txt) & quintile_txt != "") ||
      any(!is.na(quintile) & !quintile %in% 1:5))
    stop("Vérifier le format des scores et des quintiles EDI.")

  data.frame(code_iris = past_codes_iris(edi[[id_col]]),
             edi_score = score, edi_quintile = as.integer(quintile))
}

# Les éditions sont une liste nommée de tables (2011, 2015, 2017, 2021),
# préalablement harmonisées sur le référentiel IRIS fixe de PAST.
past_edi <- function(iris, editions, annees = 2013:2024,
                     id_col = "CODE_IRIS") {
  millesimes <- c(2011L, 2015L, 2017L, 2021L)
  stopifnot(id_col %in% names(iris),
            all(annees %in% 2013:2024),
            !anyDuplicated(annees))
  codes <- past_codes_iris(iris[[id_col]])
  stopifnot(!anyNA(codes), !anyDuplicated(codes))

  # Pour chaque année, retenir le dernier millésime non postérieur.
  millesime_annee <- millesimes[findInterval(annees, millesimes)]
  resultat <- lapply(unique(millesime_annee), function(millesime) {
    edi <- editions[[as.character(millesime)]]
    if (is.null(edi))
      stop("Édition EDI manquante : ", millesime)
    stopifnot(all(c("code_iris", "edi_score", "edi_quintile") %in% names(edi)))
    edi$code_iris <- past_codes_iris(edi$code_iris)
    stopifnot(!anyNA(edi$code_iris), !anyDuplicated(edi$code_iris),
              all(is.na(edi$edi_quintile) | edi$edi_quintile %in% 1:5))

    # Garder tous les IRIS, même en l'absence de correspondance ou de score.
    i <- match(codes, edi$code_iris)
    if (all(is.na(i)))
      stop("Aucun IRIS apparié pour l'EDI ", millesime)
    message("EDI ", millesime, " : ", sum(is.na(i)),
            " IRIS sans correspondance ; ",
            sum(is.na(edi$edi_quintile[i])), " sans quintile (non appariés inclus).")

    ans <- annees[millesime_annee == millesime]
    data.frame(code_iris = rep(codes, times = length(ans)),
               annee = rep(ans, each = length(codes)),
               edi_millesime = millesime,
               edi_score = rep(edi$edi_score[i], times = length(ans)),
               edi_quintile = rep(edi$edi_quintile[i], times = length(ans)))
  })
  do.call(rbind, resultat)
}
