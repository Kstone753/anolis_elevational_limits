# Locations of the large external inputs that are NOT stored in git.
# Sourced by the pipeline scripts; run everything from the project root.
#
# By default the inputs live in external_data/ (gitignored). To keep them
# somewhere else, set the ANOLIS_EXT_DATA environment variable, e.g. in
# ~/.Renviron:  ANOLIS_EXT_DATA=/path/to/anolis_external_data
#
# Expected layout (see PROCESSING.md, "Getting the external inputs"):
#   external_data/
#     gard/Gard_1_7_ranges.shp (+ .dbf .shx .prj ...)   GARD 1.7, manual download
#     squamBase.csv                                     SquamBase 1.0, manual download
#     climate/wc2.1_2.5m/wc2.1_2.5m_bio_{1..19}.tif      scripts/get_external_data.R
#     climate/wc2.1_2.5m/wc2.1_2.5m_elev.tif             scripts/get_external_data.R
#     elev_masked.tif                                   scripts/get_external_data.R

ext_dir <- Sys.getenv("ANOLIS_EXT_DATA", "external_data")

gard_file     <- file.path(ext_dir, "gard", "Gard_1_7_ranges.shp")
squam_file    <- file.path(ext_dir, "squamBase.csv")
bio_dir       <- file.path(ext_dir, "climate", "wc2.1_2.5m")
elev_raw_file <- file.path(bio_dir, "wc2.1_2.5m_elev.tif")
elev_file     <- file.path(ext_dir, "elev_masked.tif")   # elevation masked to land

ne_dir <- "derived_data/natural_earth"   # Natural Earth cache, downloaded on demand

# stop with a helpful message if an input is missing
require_files <- function(...) {
  files <- c(...)
  missing <- files[!file.exists(files)]
  if (length(missing) > 0) {
    stop("Missing input file(s):\n  ", paste(missing, collapse = "\n  "),
         "\nSee PROCESSING.md, \"Getting the external inputs\", or run ",
         "Rscript scripts/get_external_data.R", call. = FALSE)
  }
  invisible(TRUE)
}
