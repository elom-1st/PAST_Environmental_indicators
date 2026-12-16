# PAST — Inventaire des données sources
Vérification des catalogues : 16 décembre 2026. France métropolitaine, 2013–2024. Les fichiers eux-mêmes n'ont pas été téléchargés ni contrôlés. Les chemins ci-dessous sont des conventions proposées, pas des fichiers existants.

| Source | Fichiers à obtenir | Résolution native | Millésime | Accès et vérifications |
|---|---|---|---|---|
| INERIS, réanalyses CHIMERE | NetCDF journaliers PM2.5, PM10, NO2, O3 (daymean ; daymax NO2 et O3 si définition vérifiée) | 4 km jusqu'en 2017, 2 km à partir de 2018 selon documentation MRC-PE | 2013–2024 | [Cartothèque](https://www.ineris.fr/fr/recherche-appui/risques-chroniques/mesure-prevision-qualite-air/qualite-air-france-metropolitaine) ; [méthode](https://www.ineris.fr/fr/recherche-appui/risques-chroniques/mesure-prevision-qualite-air/20-ans-evolution-qualite-air). Licence ouverte pour produits publics. La documentation MRC-PE atteste l'utilisation du journalier jusqu'en 2020, pas son accès public ni sa disponibilité 2021–2024. Demander les fichiers journaliers au producteur si non accessibles. |
| PMcoarse | Aucun fichier supplémentaire : PM10 moins PM2.5 journaliers | Grilles identiques requises | 2013–2024 | Calcul R ; contrôler différences négatives. |
| Météo-France SAFRAN/SIM | QUOT_SIM2 annuels CSV.gz, dictionnaire des paramètres et référentiel de grille | env. 8 km, journalier | 2013–2024 | [Catalogue quotidien](https://www.data.gouv.fr/datasets/donnees-changement-climatique-sim-quotidienne), licence ouverte 2.0. Contrôler présence des 12 fichiers, coordonnées, unité et champ température. |
| IGN/INSEE Contours IRIS | Couche vectorielle nationale du référentiel déjà employé dans PAST | IRIS | Millésime exact à confirmer avec le référentiel du projet et de l'ABM | [Catalogue](https://www.data.gouv.fr/datasets/contours-iris-r-2), [INSEE](https://www.insee.fr/fr/information/2017372). Ne pas substituer automatiquement le dernier millésime. |
| IGN BD TOPO | Tronçons routiers, champ importance | Tronçon | 2024 privilégié si accessible ; sinon millésime unique documenté | [Catalogue](https://www.data.gouv.fr/datasets/bd-topo-r), licence ouverte. Vérifier archives 2024 ; classes 1 et 2 confondues. |
| Géorisques ICPE | Base installations industrielles comprenant fonctionnement et cessation, de préférence couche ponctuelle | Établissement | Un seul millésime à documenter, 2024 si accessible | [Catalogue](https://www.georisques.gouv.fr/donnees/bases-de-donnees). Ne pas utiliser la couche limitée aux sites non en cessation. Vérifier les statuts, régime ICPE, coordonnées, dates réelles de cessation si présentes. Certains sites inspectés ne sont pas ICPE. |
| MapInMed EDI | edi2011-iris.xls | IRIS | 2011 | [Catalogue EDI2011](https://www.data.gouv.fr/datasets/indice-de-defavorisation-sociale-edi-european-deprivation-index-pour-la-france-metropolitaine-version-2011), licence ouverte 2.0. Score, quintiles nationaux et référentiel géographique à contrôler. Ne pas recalculer les quintiles sur les IRIS greffés. |
| INSEE grille communale de densité | Table communale à trois classes | Commune | Grille 2022 proposée, géographie 2024 disponible ; à valider avec référentiel IRIS | [Catalogue](https://www.insee.fr/fr/information/6439600). Affecter la classe communale aux IRIS, pas une mesure propre à chaque IRIS. |
| INSEE population IRIS (si nécessaire aux descriptifs) | Population du recensement à l'IRIS, identifiants et millésime | IRIS | Millésime à fixer selon usage | [INSEE](https://www.insee.fr/). Pas de pondération des concentrations par population dans le traitement validé. |

## Points prioritaires avant lancement
1. INERIS : accès au journalier 2013–2024 ; documenter les unités, les dates, les variables et les grilles, et confirmer la définition du maximum O3 (MDA8 ou maximum horaire). Ne pas utiliser les produits annuels Zenodo comme substitut au journalier. Référence Real et al. (2022), https://doi.org/10.5194/essd-14-2419-2022 ; dépôt https://zenodo.org/records/5043645.
2. Harmoniser le référentiel IRIS, EDI2011 et les codes communes de la grille de densité ; vérifier les changements de contours et de codes, les doublons, les non-appariements. Ne pas imputer automatiquement.
3. Enregistrer pour chaque fichier le nom original, millésime, source, date d'acquisition, licence et, si possible, empreinte SHA256.

## Organisation proposée des fichiers locaux
```
donnees_brutes/
  ineris/
  safran/
  iris/
  bdtopo/
  icpe/
  edi/
  urbanisation/
  population/
resultats/
```
Conserver les fichiers originaux hors du dépôt Git. Les chemins réels seront renseignés dans config.yml. Les données individuelles REIN/SNDS ne sont pas nécessaires pour construire la base environnementale et ne doivent pas être déposées sur GitHub.

## Périmètre
Les métaux atmosphériques et mesures Geod'air constituent un volet distinct du traitement des réanalyses ; leur faisabilité et l'assignation à l'IRIS doivent être documentées séparément. Aucun raster national de métaux ni méthode d'interpolation n'est présumé disponible. [API des mesures réglementées](https://www.data.gouv.fr/dataservices/api-mesure-des-concentrations-de-polluants-atmospheriques-reglementes).
