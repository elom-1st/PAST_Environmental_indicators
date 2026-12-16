# Journal des adaptations PAST

## 2026-12-15 — Lot 01 : PM2.5 annuel

Source : [MRC-PE, script original](https://github.com/LGCgE-SIGLES/MRC-PE_Environmental_profiles/blob/main/1%20Contamination%20levels%20of%20environmental%20media/Air%20pollution/scripts/pm25/1_pm25_means.R), blob `5fe470cc4e3355739098485d87bcbfd89f713d1f`. Citation : Paumelle M, Deram A, Lanier C, Occelli F (2026), https://doi.org/10.57745/CDXXH6. Licence Apache-2.0 conservée.

- Branche `past-iris`, scripts originaux inchangés.
- Module `PAST/R/pollution_atmospherique/pm25_annual.R` : fonction paramétrable pour un fichier NetCDF journalier et des contours IRIS, calcul annuel puis extraction pondérée par surface sur grille native. Sortie IRIS-année avec unité source, couverture spatiale et nombre de cellules valides.
- Choix provisoires : année complète obligatoire à chaque cellule; pas d'imputation; pas de rééchantillonnage 4 km vers 2 km. Surface de couverture approximée à partir des fractions de cellule et surfaces géodésiques; vérifier cohérence numérique avec la surface IRIS. Aucun gain de résolution revendiqué.
- À valider : variable NetCDF, calendrier, unités (conversion en µg/m³ si nécessaire), dépendances R, structure de sortie exactextractr, couverture minimale, cohérence sur cas synthétiques et Lyon, référentiel IRIS stable, disponibilité 2021–2024. Les données originales documentent 2009–2020.
- Statut : code brouillon non exécuté, non validé. Ne pas utiliser pour analyse définitive.

## Architecture cible

Quarto pilote les modules R sélectionnés via un fichier de configuration YAML (chemins et paramètres). Environnement renv spécifique à PAST à créer après tests. Données brutes hors Git; ne jamais déposer de données individuelles de santé. Sorties et rapports de contrôle séparés. Les 22 scripts air seront audités avant sélection définitive; réseau routier et installations industrielles également.

## 2026-12-16 : simplification du module PM2.5

Fonctions usuelles de terra et exactextractr, commentaires en français et vérifications essentielles. Le nombre de cellules valides n'est plus exporté. Règle provisoire de complétude journalière conservée. Le test `PAST/tests/test_ponderation_spatiale.R` vérifie la pondération sur deux cellules synthétiques (résultat théorique : 16,67). Test écrit mais non exécuté : R indisponible dans l'environnement de travail. Aucun traitement réel INERIS effectué. La couverture reste une information de qualité, sans seuil d'exclusion définitif.

## 2026-12-16 : dépassements et évolution PM2.5

Scripts sources examinés : `2_pm25_exceedance_days.R` (blob c78285ec1f16e755d8c23cf57d3f3b8f38bc8e99) et `3_pm25_trends.R` (blob 1765e9626392348bbba36dbd652e4ed881e1e9ef). Les dépassements journaliers (>15 µg/m³ par défaut) sont désormais calculés dans le même module que les moyennes annuelles, après contrôle des unités. Le résultat est une moyenne spatiale de nombres de jours, et non le nombre de jours où la moyenne journalière de l'IRIS dépasse le seuil. Le module `pm25_evolution.R` compare les moyennes annuelles IRIS de deux périodes paramétrables, sans recalcul raster. Il estime un ratio de moyennes IRIS et non une moyenne spatiale de ratios cellulaires comme dans MRC-PE. Les périodes doivent être complètes pour chaque IRIS; vérifier la comparabilité des couvertures spatiales et unités avant interprétation. Aucun choix définitif des périodes. Modules non exécutés ni validés sur données réelles.

## 2026-12-16 : adaptation PM10 et mutualisation PM

Scripts PM10 examinés : `1_pm10_means.R` (6a59f530850a06a6e5534e92e30e6c6b06ed1a3b), `2_pm10_exceedance_days.R` (434a3fc86bd24b293fb30f79979c296fca2dd2d7), `3_pm10_trends.R` (fa36255936edaf4374afa1b1b6e66b5d87589869). Le code source utilise 2007–2020 pour les moyennes et dépassements, 2009–2014 vs 2015–2020 pour l'évolution. Le seuil journalier PM10 est 45 µg/m³. Les nouveaux modules `pm_annual.R` et `pm_evolution.R` traitent PM25 et PM10 via le paramètre polluant, en format long IRIS-année-polluant. Ils remplacent fonctionnellement les modules spécifiques PM25 pour le futur workflow, mais ceux-ci sont conservés à ce stade. Même méthode de pondération spatiale et de comparaison des périodes que pour PM25. Pas de calcul supplémentaire sur les rasters pour l'évolution. Les données réelles et les tests R restent à exécuter. Ne pas interpréter les sorties comme validées.

## 2026-12-16 : adaptation NO2

Six scripts NO2 examinés : 1a/1b moyennes, 2a/2b dépassements, 3a/3b évolution (daymean/daymax). Les nouveaux modules `air_annual.R` et `air_evolution.R` généralisent les modules PM en distinguant polluant et mesure. Seuil 25 µg/m³ pour les deux séries NO2, comme dans le code source; pour daymax il s'agit d'un seuil descriptif, non d'une recommandation OMS pour le maximum journalier. Les périodes restent paramétrables. Les fichiers d'entrée daymean et daymax doivent être identifiés correctement; le code ne vérifie pas encore leur identité dans les métadonnées. Les modules précédents restent dans la branche pour traçabilité. Statut : non exécuté, non validé. Bilan : 12/22 scripts sources air examinés et adaptés.

## 2026-12-16 : ozone et extraction journalière/mensuelle

Sélection O3 discutée avec le doctorant : concentrations journalières, mensuelles et annuelles, MDA8 journalier et moyennes annuelle et mai-octobre, dépassements de 100 µg/m³ sur MDA8. Le module air_annual.R prend en charge les indicateurs annuels et saisonniers; daymax O3 reste bloqué tant que la définition MDA8 n'est pas confirmée dans les métadonnées. Les autres indicateurs O3 ne sont pas définitivement exclus. Le nouveau module air_daily_monthly.R extrait les concentrations par jour et IRIS, par lots mensuels, et calcule les moyennes mensuelles à partir de ces valeurs. Couverture spatiale journalière et minimale mensuelle rapportée; aucune imputation, mois complet requis provisoirement. Attention : les surfaces valides peuvent varier selon les jours; les moyennes temporelles de valeurs IRIS ne sont donc pas nécessairement identiques aux extractions des rasters de moyennes annuelles à masque complet. Le traitement par mois limite la taille des objets raster, mais les tables journalières annuelles restent en mémoire. Prévoir export par année/polluant et tester les performances. Disponibilité 2021–2024 et définition MDA8 non confirmées. Code non exécuté, non validé.

## PMcoarse et audit des sources d'émission

Extension propre à PAST : `pmcoarse.R` calcule PM10 − PM2.5 par cellule et jour, uniquement sur grilles et calendriers identiques, en µg/m³. Les différences négatives sont comptabilisées puis exclues (règle provisoire à valider), sans mise à zéro. Les modules `air_annual.R` et `air_daily_monthly.R` acceptent désormais un SpatRaster PMCOARSE. Aucun seuil de dépassement par défaut. Code non exécuté. Pertinence rénale : PMID 27713105 et 37977376 (hors transplantation).

Audit des sources MRC-PE : `2 Proximity to emission sources/Road network/README.md` et `scripts/compute_road_network_density_bdtopo.R` (blob ab642b9573f41d983b981044a9ef33301f56a1f5) : densité des routes BD TOPO 2024 pour classes d'importance 1, 1–2, 1–4 (km/km²), sans trafic mesuré. `Facilities classified for environmental protection/README.md` : ICPE S3IC 2024, KDE 4 km et agrégation communale dans QGIS, sans code R. Les deux sources sont des instantanés, non des historiques. Littérature : proximité routière et fonction rénale post-greffe PMID 41308727 ; distance aux parcs pétrochimiques et glomérulonéphrite PMID 35016869. Proposition à discuter avec le doctorant : distance centroïde IRIS–route à fort trafic et centroïde IRIS–installation industrielle pertinente, densité routière et KDE éventuellement complémentaires. Distances territoriales, non individuelles. Aucune adaptation de proximité engagée avant validation de la sélection.
