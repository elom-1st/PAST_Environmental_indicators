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
