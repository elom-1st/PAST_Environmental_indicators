# À exécuter depuis la racine du dépôt : Rscript PAST/tests/test_territoire.R
source("PAST/R/socio_territorial/edi.R")
source("PAST/R/socio_territorial/urbanisation.R")
source("PAST/R/sources_emission/distances_sources.R")

# Deux IRIS appariés et un IRIS absent des éditions EDI.
iris <- data.frame(CODE_IRIS = c("010010101", "2A0040101", "010010102"))
millesimes <- c(2011L, 2015L, 2017L, 2021L)
editions <- setNames(lapply(seq_along(millesimes), function(j)
  data.frame(code_iris = c("10010101", "2A0040101"),
             edi_score = c(j, -j), edi_quintile = c(j, 5L))), millesimes)
edi <- past_edi(iris, editions)
un_iris <- edi[edi$code_iris == "010010101", ]
stopifnot(nrow(edi) == 36,
          identical(un_iris$annee, 2013:2024),
          identical(un_iris$edi_millesime,
                    rep(millesimes, c(2, 2, 4, 4))),
          all(un_iris$edi_quintile == rep(1:4, c(2, 2, 4, 4))),
          all(is.na(edi$edi_quintile[edi$code_iris == "010010102"])))

# Exclure la fermeture en 2012, conserver celle du 1er janvier 2013,
# celle de 2020, le site en fonctionnement et la fermeture non datée.
icpe <- st_sf(
  id = 1:5,
  statut = c("cessation", "cessation", "cessation", "fonctionnement", "cessation"),
  fermeture = c("2012-12-31", "2013-01-01", "2020-05-01", NA, NA),
  geometry = st_sfc(lapply(1:5, function(i) st_point(c(700000 + i, 6600000))),
                    crs = 2154))
retenues <- past_prepare_icpe(icpe, statut_col = "statut",
                              statuts_retenus = c("fonctionnement", "cessation"),
                              cessation_col = "fermeture")
stopifnot(identical(retenues$id, 2:5))
# Deux IRIS d'une même commune partagent la classe communale ;
# le millésime est actualisé en 2018 puis en 2021.
iris$INSEE_COM <- c("01001", "01001", "01002")
grilles <- list(
  "2010" = data.frame(code_commune = "1001", urbanisation = 3L),
  "2018" = data.frame(code_commune = "01001", urbanisation = 2L),
  "2021" = data.frame(code_commune = "01001", urbanisation = 1L))
urb <- past_urbanisation(iris, grilles)
stopifnot(nrow(urb) == 36,
          all(urb$urbanisation[urb$code_iris == "010010101"] ==
                rep(c(3L, 2L, 1L), c(5, 3, 4))),
          identical(urb$urbanisation[urb$code_iris == "010010101"],
                    urb$urbanisation[urb$code_iris == "2A0040101"]),
          all(is.na(urb$urbanisation[urb$code_iris == "010010102"])))
message("Tests EDI, ICPE et urbanisation réussis.")
