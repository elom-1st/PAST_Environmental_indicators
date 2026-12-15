# Copyright and attribution: adapted from MRC-PE project,
# Paumelle M, Deram A, Lanier C, Occelli F (2026).
# https://doi.org/10.57745/CDXXH6
# Original: 1 Contamination levels of environmental media/Air pollution/scripts/pm25/1_pm25_means.R
# Original code licensed Apache-2.0; see repository LICENSE.
# Modified for PAST: 2026-12-15. Native grids, exact area weighting,
# annual IRIS-level output, explicit quality controls.
# Draft: not validated on INERIS input files.

past_pm25_annual <- function(nc_path, iris_path, year, id_col = "CODE_IRIS",
                            variable = NULL) {
  stopifnot(length(year) == 1L, is.finite(year), year == as.integer(year),
            file.exists(nc_path), file.exists(iris_path))
  for (pkg in c("terra", "sf", "exactextractr")) {
    if (!requireNamespace(pkg, quietly = TRUE)) stop("Missing package: ", pkg)
  }
  r <- if (is.null(variable)) terra::rast(nc_path) else
    terra::rast(nc_path, subds = variable)
  if (!nzchar(terra::crs(r))) stop("Missing raster CRS")
  dates <- terra::time(r)
  expected <- seq(as.Date(sprintf("%d-01-01", year)),
                  as.Date(sprintf("%d-12-31", year)), by = "day")
  if (!inherits(dates, c("Date", "POSIXt")) ||
      !identical(as.Date(dates, tz = "UTC"), expected)) {
    stop("Daily time axis does not match the requested calendar year")
  }
  u <- unique(terra::units(r))
  if (length(u) != 1L || is.na(u) || !nzchar(u)) {
    stop("Missing or inconsistent concentration units: verify NetCDF metadata")
  }
  iris <- sf::st_read(iris_path, quiet = TRUE)
  if (is.na(sf::st_crs(iris))) stop("Missing IRIS CRS")
  if (!id_col %in% names(iris)) stop("Missing IRIS identifier")
  ids <- as.character(iris[[id_col]])
  if (anyNA(ids) || any(!grepl("^[0-9A-Z]{9}$", ids)) || anyDuplicated(ids))
    stop("IRIS identifiers must be unique nine-character codes")
  if (any(sf::st_is_empty(iris)) || any(!sf::st_is_valid(iris)))
    stop("Empty or invalid IRIS geometries: repair explicitly upstream")
  if (any(!as.character(sf::st_geometry_type(iris)) %in% c("POLYGON","MULTIPOLYGON")))
    stop("IRIS geometry must be polygonal")
  iris_r <- sf::st_transform(iris, terra::crs(r))
  # Annual mean requires all daily values for each raster cell.
  # No automatic imputation; missing/invalid days invalidate that cell.
  annual <- terra::app(r, function(x) {
    if (any(!is.finite(x)) || any(x < 0)) NA_real_ else mean(x)
  })
  names(annual) <- "pm25"
  # True cell surface area is used in addition to intersection fractions.
  area <- terra::cellSize(annual, unit = "m")
  out <- exactextractr::exact_extract(
    annual, iris_r, function(values, coverage_fraction, weights) {
      a <- coverage_fraction * weights
      valid <- is.finite(values) & is.finite(a) & a > 0
      denom <- sum(a[valid])
      c(mean = if (denom > 0) sum(values[valid] * a[valid]) / denom else NA_real_,
        valid_area_m2 = denom,
        cells = sum(valid))
    }, weights = area, progress = FALSE)
  # exactextractr returns a list of named vectors or a data frame depending on version.
  if (is.list(out) && !is.data.frame(out)) out <- do.call(rbind, out)
  out <- as.data.frame(out)
  if (!all(c("mean","valid_area_m2","cells") %in% names(out)))
    stop("Unexpected extraction result structure")
  iris_area <- as.numeric(sf::st_area(sf::st_transform(iris, 3035)))
  data.frame(code_iris = ids, year = as.integer(year),
             pm25 = out$mean, source_unit = u,
             valid_area_fraction = out$valid_area_m2 / iris_area,
             n_cells = out$cells, stringsAsFactors = FALSE)
}
