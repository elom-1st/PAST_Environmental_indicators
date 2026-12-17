# PAST - Inventaire des données sources

Inventaire actualisé le 16 décembre 2026 à la suite des modifications d'Elom. France métropolitaine, période 2013-2024. Les millésimes retenus sont les cibles de travail ; un premier test local national a été réalisé sur le NO₂ 2015 et les codes EDI 2015.

| Données | Producteur | Période ou millésime retenu | Format | Accès |
|---|---|---|---|---|
| PM2.5, PM10, NO₂, O₃ | INERIS | 2013-2024 | NetCDF | [Accès](https://www.ineris.fr/fr/recherche-appui/risques-chroniques/mesure-prevision-qualite-air/qualite-air-france-metropolitaine) |
| PMcoarse | Calcul sous R | 2013-2024 | NetCDF en entrée | PM10 − PM2.5 |
| Température SAFRAN | Météo-France | 2013-2024 | CSV.gz | [Accès](https://www.data.gouv.fr/datasets/donnees-changement-climatique-sim-quotidienne) |
| Contours IRIS | IGN / INSEE | 2024-01-01 (test ; à confirmer avec l'ABM) | Données vectorielles | [Accès](https://www.data.gouv.fr/datasets/contours-iris-r-2) |
| Réseau routier BD TOPO | IGN | 2024 | Données vectorielles | [Accès](https://www.data.gouv.fr/datasets/bd-topo-r) |
| Installations classées | Géorisques | 2013-2024 | Shapefile ou CSV | [Accès](https://www.georisques.gouv.fr/donnees/bases-de-donnees) |
| EDI | MapInMed | 2011, 2015, 2017, 2021 | Excel | [2011](https://www.data.gouv.fr/datasets/indice-de-defavorisation-sociale-edi-european-deprivation-index-pour-la-france-metropolitaine-version-2011), [2015](https://www.data.gouv.fr/datasets/indice-de-defavorisation-sociale-edi-european-deprivation-index-pour-la-france-metropolitaine-version-2015), [2017](https://www.data.gouv.fr/datasets/indice-de-defavorisation-sociale-edi-european-deprivation-index-pour-la-france-metropolitaine-version-2017), [2021](https://www.data.gouv.fr/datasets/indice-de-defavorisation-sociale-edi-european-deprivation-index-pour-la-france-metropolitaine-version-2021) |
| Degré d'urbanisation | INSEE | Population 2010, 2018, 2021 | Excel | [Grilles historiques 2010](https://www.insee.fr/fr/information/2114627), [grille 2022 (Fideli 2018)](https://www.insee.fr/fr/information/6439600), [grille 2025 (RP 2021)](https://www.insee.fr/fr/information/8571524) |

## Points de vigilance avant lancement

- **INERIS :** réanalyses CHIMERE journalières, mailles de 4 km jusqu'en 2017 et 2 km à partir de 2018 selon la documentation MRC-PE jusqu'en 2020. L'accès au journalier 2013-2024 (notamment 2021-2024) et la résolution après 2020 restent à confirmer. Vérifier dates, unités, variables et définition du maximum O₃ (MDA8 ou maximum horaire). [Méthode](https://www.ineris.fr/fr/recherche-appui/risques-chroniques/mesure-prevision-qualite-air/20-ans-evolution-qualite-air), Real et al. (2022), https://doi.org/10.5194/essd-14-2419-2022. Les données annuelles https://zenodo.org/records/5043645 ne remplacent pas les données journalières.
- **PMcoarse :** grilles quotidiennes identiques nécessaires pour la soustraction ; contrôler les différences négatives.
- **SAFRAN :** grille native de 8 km, T en °C, dates AAAAMMJJ, LAMBX/LAMBY en hectomètres (conversion ×100 en mètres), Lambert II étendu (EPSG:27572). [Dictionnaire Météo-France](https://donneespubliques.meteofrance.fr/client/document/liste-parametres-sim-quot_379.pdf). Test national 2015 réalisé avec `past_temperature_safran()` : 48 457 IRIS avec température annuelle (99,77 %), moyenne 12,02 °C, médiane 11,91 °C, min. 0,74 °C, max. 17,22 °C. Les 112 IRIS sans température annuelle ont une couverture spatiale quotidienne minimale inférieure au seuil de 99 % (0 à 98,99 % ; médiane 89,78 %). Les laisser manquants pour le test, sans relâcher le seuil ; contrôler la couverture et les schémas de fichiers pour chaque autre année avant l'analyse définitive.
- **IRIS :** le fichier téléchargé pour le test est `CONTOURS-IRIS_3-0__SHP_LAMB93_FXX_2024-01-01.7z` (48 569 entités métropolitaines). Confirmer que le référentiel fixe de PAST est compatible avec les codes résidentiels fournis par l'ABM. Vérifier les correspondances historiques des codes et contours avec les EDI ; ne pas substituer automatiquement le dernier référentiel.
- **BD TOPO :** classes d'importance 1 et 2 réunies ; confirmer l'accès au millésime 2024. Distance fixe par IRIS, pas de mesure directe du trafic.
- **ICPE :** 2013-2024 désigne la période d'étude, non une série historique disponible confirmée. Utiliser une base incluant les installations en fonctionnement et en cessation, vérifier les statuts, régime, coordonnées et dates disponibles. La [base Géorisques](https://www.georisques.gouv.fr/risques/installations/donnees) ne recense pas systématiquement toutes les installations déclarées et inclut certains sites inspectés non ICPE. Règle validée : retenir les sites en fonctionnement et en cessation, exclure les sites dont la cessation est datée avant le 1er janvier 2013, conserver ceux dont la date de cessation est inconnue en signalant l'incertitude. Une seule distance est calculée par IRIS à partir de cette sélection fixe, idéalement avec une base de 2024. Avec un fichier plus récent, vérifier le risque d'inclusion de sites ouverts après 2024. Pas de reconstruction annuelle ni de sélection par secteur d'activité.
- **EDI :** les quatre éditions sont publiées par MapInMed à l'IRIS. Fichiers attendus : edi2011-iris.xls, edi2015-alliris.xlsx, 20241104-edi2017-iris.xlsx, EDI2021_IRIS_FM.xlsx. Les composantes de l'indice évoluent entre éditions. Vérifier les quintiles nationaux de chaque version et l'harmonisation géographique ; ne pas recalculer les quintiles sur les IRIS greffés. Règle d'affectation validée : EDI 2011 pour 2013-2014 ; EDI 2015 pour 2015-2016 ; EDI 2017 pour 2017-2020 ; EDI 2021 pour 2021-2024. Le module `R/socio_territorial/edi.R` produit une table IRIS-année avec score, quintile et millésime. Il suppose des éditions géographiquement harmonisées au préalable ; aucun appariement spatial historique n'est présumé. Test local du 17/12/2026 : `edi2015-alliris.xlsx` contient 48 843 codes uniques et 259 des 48 569 IRIS du référentiel 2024 n'ont pas de correspondance exacte (0,53 %). La géographie de calcul de l'EDI 2015 reste à confirmer auprès du producteur ; une égalité de codes ne garantit pas la stabilité des contours. Le test technique peut conserver les absences en NA, sans préjuger de la règle de traitement finale.
- **Urbanisation :** trois classes communales (dense, intermédiaire, rurale). Les grilles historiques 2010-2017 reposent sur les données de population 2010 ; la grille 2022 sur Fideli 2018 et la grille 2025 sur RP 2021. Les archives par année de géographie ne sont pas des mesures annuelles indépendantes. Règle validée : 2010 pour 2013-2017, 2018 pour 2018-2020, 2021 pour 2021-2024. Regrouper les catégories rurales des anciennes grilles ; les évolutions de méthode et de source empêchent de considérer tout changement comme une évolution réelle. Choisir la géographie de diffusion compatible avec le référentiel PAST, vérifier les correspondances communales historiques et les codes de classes. Le module `R/socio_territorial/urbanisation.R` est paramétrable. Test national 2015 : `grille_densite_2010_4n_geo2017.xlsx` (population 2010, géographie 2017), en-têtes `CODGEO` et `DENS` à la cinquième ligne. Après rattachement des arrondissements municipaux à Paris (75056), Lyon (69123) et Marseille (13055), 48 565 des 48 569 IRIS sont appariés (99,99 %). Les quatre non appariés restent manquants pour le test. La concordance des limites communales 2017/2024 reste à confirmer pour l'analyse définitive.
- **Population IRIS :** facultative pour les descriptifs, non retenue comme donnée indispensable. Pas de pondération des concentrations par population dans le traitement validé.

Pour chaque fichier, enregistrer le nom original, millésime, source, date d'acquisition, licence et, si possible, empreinte SHA256.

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
Conserver les fichiers originaux hors du dépôt Git. Le fichier `config.yml` est le modèle versionné ; renseigner le dossier racine unique `dossier_donnees` dans sa copie locale `config.local.yml` et les noms de fichiers relatifs à celui-ci. Les sous-dossiers proposés ci-dessus sont facultatifs. Le document `PAST.qmd` orchestre les modules, avec un premier test NO₂ 2015 sur l'ensemble des IRIS métropolitains par défaut. Les données individuelles REIN/SNDS ne sont pas nécessaires pour construire la base environnementale et ne doivent pas être déposées sur GitHub.

## Périmètre
Les métaux atmosphériques et mesures Geod'air constituent un volet distinct du traitement des réanalyses ; leur faisabilité et l'assignation à l'IRIS doivent être documentées séparément. Aucun raster national de métaux ni méthode d'interpolation n'est présumé disponible. [API des mesures réglementées](https://www.data.gouv.fr/dataservices/api-mesure-des-concentrations-de-polluants-atmospheriques-reglementes).
