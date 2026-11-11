# Download / build the large external inputs that are not stored in git.
# Run once, from the project root:  Rscript scripts/get_external_data.R
#
# Files go to external_data/ (or $ANOLIS_EXT_DATA, see scripts/paths.R).
# Existing files are never re-downloaded or overwritten.
#
#   WorldClim 2.1 2.5' BIO variables   downloaded (geodata)      ~ 0.6 GB
#   WorldClim 2.1 2.5' elevation       downloaded (geodata)
#   elev_masked.tif                    built: elevation masked to Natural Earth
#                                      1:10m land with lakes erased (same recipe
#                                      as lizard-global-biogeo/temp-vs-other-factors.qmd)
#   GARD 1.7 ranges, SquamBase         manual download; this script only checks
#                                      that they are in place

library(terra)
library(geodata)
library(rnaturalearth)

source("scripts/paths.R")
dir.create(ext_dir, showWarnings = FALSE, recursive = TRUE)
options(timeout = max(3600, getOption("timeout")))   # the BIO zip is large

# ---- WorldClim 2.1, 2.5 arc-minutes ---------------------------------------
# geodata saves to <path>/climate/wc2.1_2.5m/, which is bio_dir
bio_files <- file.path(bio_dir, sprintf("wc2.1_2.5m_bio_%d.tif", 1:11))
if (!all(file.exists(bio_files))) {
  message("Downloading WorldClim 2.1 BIO variables ...")
  worldclim_global(var = "bio", res = 2.5, path = ext_dir)
}
if (!file.exists(elev_raw_file)) {
  message("Downloading WorldClim 2.1 elevation ...")
  worldclim_global(var = "elev", res = 2.5, path = ext_dir)
}

# ---- elevation masked to land (Natural Earth 1:10m land minus lakes) -------
load_ne <- function(type) {
  path <- file.path(ne_dir, paste0("ne_10m_", type, ".gpkg"))
  if (!file.exists(path)) {
    dir.create(ne_dir, showWarnings = FALSE, recursive = TRUE)
    ne_download(scale = 10, type = type, category = "physical",
                destdir = ne_dir, load = FALSE)
  }
  vect(path)
}

if (!file.exists(elev_file)) {
  message("Building ", elev_file, " ...")
  land  <- load_ne("land")  |> aggregate()
  lakes <- load_ne("lakes") |> aggregate()
  land  <- erase(land, lakes)
  elev  <- mask(rast(elev_raw_file), land)
  writeRaster(elev, elev_file, overwrite = FALSE)
}

# ---- manual downloads: only check ------------------------------------------
manual <- c(
  gard_file = paste0(
    "GARD 1.7 range maps (~860 MB). Download from Zenodo ",
    "https://zenodo.org/records/6499637 (or Dryad doi:10.5061/dryad.9cnp5hqmb) ",
    "and put all Gard_1_7_ranges.* files in ", dirname(gard_file), "/. ",
    "Only needed to rebuild derived_data/anolis_ranges.gpkg, which is in git."),
  squam_file = paste0(
    "SquamBase 1.0 (Meiri 2024). Download from Dryad doi:10.5061/dryad.76hdr7t3b, ",
    "save the species-trait sheet as CSV to ", squam_file, ".")
)
paths <- c(gard_file = gard_file, squam_file = squam_file)
for (f in names(paths)) {
  if (file.exists(paths[[f]])) {
    message("OK       ", paths[[f]])
  } else {
    message("MISSING  ", paths[[f]], "\n         ", manual[[f]])
  }
}
message("OK       ", elev_file)
message("OK       ", bio_dir)
