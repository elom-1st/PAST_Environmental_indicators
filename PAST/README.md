# PAST : adapter MRC-PE à l'échelle IRIS

Ce dossier contient les scripts R adaptés ou développés pour PAST, en complément des scripts originaux de Paumelle et al. (2026), [MRC-PE](https://doi.org/10.57745/CDXXH6), sous licence Apache 2.0. Les résultats sont destinés à la France métropolitaine, période 2013-2024.

## Premier essai dans RStudio

1. Télécharger le dépôt, branche `past-iris`, et ouvrir le dossier `PAST`. Installer R et Quarto si nécessaire.
2. Installer une fois les packages nécessaires dans la console R :

```r
install.packages(c("yaml", "sf", "terra", "exactextractr", "data.table",
                   "dplyr", "readxl", "knitr", "rmarkdown", "R.utils"))
```

3. Télécharger les données nationales selon [l'inventaire](documentation/inventaire_donnees.md) et les conserver dans un dossier de données unique, local et hors GitHub. Le premier test spatial nécessite le référentiel IRIS national (`CONTOURS-IRIS.shp` et fichiers associés) et le raster **annuel** NO2 INERIS (`FRA_2015_NO2.nc`). Le fichier annuel permet de contrôler l'agrégation géographique mais pas les sorties journalières, mensuelles ni les dépassements.
4. Copier `config.yml` en `config.local.yml`. Renseigner une seule fois `dossier_donnees` avec le chemin de ce dossier (ex. `C:/Users/Elom/Documents/PAST_Donnees`), puis les noms exacts des fichiers dans les champs `fichier` ou `fichiers`. Un sous-dossier relatif est possible (ex. `ineris/NO2_2015.nc`), sans répéter le chemin racine. Conserver ensemble les composants de chaque Shapefile. Par défaut, seul le raster annuel NO2 est activé (`source: annuelle`), pour 2015 et l'ensemble des IRIS métropolitains (`departements: []`). Adapter les noms de colonnes/variables aux fichiers. Aucun code du document Quarto à modifier.
5. Ouvrir `PAST.qmd` puis cliquer sur **Render**. Dans un terminal ouvert dans le dossier `PAST`, l'équivalent est `quarto render PAST.qmd`.
6. Examiner le rapport, les valeurs manquantes, l'unité, le nombre d'IRIS et comparer quelques IRIS (notamment ceux déjà traités dans QGIS). Une différence peut provenir de la méthode de pondération ou du support spatial. Aucun téléchargement distinct pour Lyon n'est nécessaire. Quand les NetCDF journaliers seront obtenus, remplacer `source: annuelle` par `source: journaliere` dans la série NO2 et renseigner le nom du fichier correspondant. Activer ensuite les autres modules sur une année, puis passer à 2013-2024.

## Passer à l'ensemble des traitements

Modifier uniquement `config.local.yml` : préciser les années, conserver `departements: []` pour la France métropolitaine (ou renseigner un filtre pour un contrôle local), activer les modules désirés, renseigner les noms de fichiers, variables et paramètres vérifiés. Utiliser un dossier de sortie distinct pour chaque configuration, notamment pour passer du premier test national à la production complète. Un chemin annuel peut contenir le texte `{annee}` ; si les noms de fichiers diffèrent, remplacer ce chemin par une correspondance YAML (ex. `{"2015": "chemin/NO2_2015.nc", "2016": "chemin/autre_nom.nc"}`).

Les fichiers EDI et les grilles d'urbanisation peuvent être lus directement une fois leur compatibilité géographique vérifiée ; une harmonisation préalable est nécessaire si le référentiel diffère. L'affectation de l'urbanisation 2010/2018/2021 est validée (2013-2017, 2018-2020, 2021-2024). Les noms de feuilles, champs, formats des dates, unités SAFRAN et définition MDA8 restent à confirmer sur les fichiers réels. La base des ICPE doit contenir les sites réellement classés en fonctionnement ou cessation ; si la date de cessation est absente, l'exclusion des sites fermés avant 2013 ne peut être assurée.

## Résultats

- `base_iris_annee.rds` : base annuelle assemblée, une ligne par IRIS et année (format R préservant les identifiants texte).
- `base_iris_annee.csv.gz` : même table, en CSV comprimé ; lire `code_iris` en texte.
- `pollution/` : résultats par année au format long, seuils et couvertures, exports jour/mois si activés, bilan PMcoarse et évolutions si activés.
- `temperature/` : exports jour/mois/année si activés.
- Tables EDI, urbanisation et distances si activées.
- `bilan_manquants.csv`, `config_utilisee.yml` et `sessionInfo.txt` : traçabilité du traitement.

Les fichiers bruts, les données de santé REIN/SNDS, les paramètres locaux et les résultats ne doivent pas être versionnés. Le dossier de données externe au dépôt est recommandé. Les fichiers dans `donnees_brutes/` et `resultats/`, ainsi que `config.local.yml`, sont ignorés par Git.

## Validation et reproductibilité

Les scripts et tests synthétiques n'ont pas encore été exécutés faute de R dans l'environnement de développement. Depuis la **racine du dépôt**, une fois les packages installés :

```sh
Rscript PAST/tests/test_ponderation_spatiale.R
Rscript PAST/tests/test_territoire.R
```

Après validation du pilote, figer les versions réellement utilisées avec `renv` dans le dossier PAST : installer `renv`, puis appeler `renv::init()` et `renv::snapshot()`. Aucun verrou de versions n'a été généré artificiellement avant exécution réelle.

Les fichiers journaliers INERIS 2021-2024 et les définitions du maximum O3 restent à confirmer auprès du producteur. Les métaux par Geod'air et les analyses de santé feront l'objet d'un traitement distinct.
