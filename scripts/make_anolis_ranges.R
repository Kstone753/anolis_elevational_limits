# Extract the GARD 1.7 range maps of Anolis species and remove water bodies
# (ocean and lakes), following the land mask used in
# lizard-global-biogeo/temp-vs-other-factors.qmd (Natural Earth 1:10m land
# polygons with lakes erased).
#
# Ranges are NOT refined by elevation here; that is a later step.
# The GARD shapefile is only read, never modified.
#
# Run from the project root:  Rscript scripts/make_anolis_ranges.R
#
# Output: derived_data/anolis_ranges.gpkg (tracked by git), one polygon per
# species with columns
#   binomial, TaxonID, group, family
#   gard_area_km2   area of the original GARD polygon (GARD "area" field)
#   land_area_km2   area left after removing water

library(terra)
library(rnaturalearth)

source("scripts/paths.R")   # gard_file, ne_dir
output_file <- "derived_data/anolis_ranges.gpkg"
log_file    <- "derived_data/logs/anolis_ranges_dropped.csv"

require_files(gard_file)
dir.create(ne_dir, showWarnings = FALSE, recursive = TRUE)

# ---- Anolis ranges from GARD ----------------------------------------------
anolis <- vect(
  gard_file,
  query = "SELECT * FROM Gard_1_7_ranges WHERE binomial LIKE 'Anolis %'"
)
anolis <- makeValid(anolis)   # a few GARD polygons are invalid
names(anolis)[names(anolis) == "area"] <- "gard_area_km2"
message(nrow(anolis), " Anolis species read from GARD")

# ---- land polygons without lakes (Natural Earth, 1:10m) -------------------
# downloaded once into ne_dir, then loaded from there
load_ne <- function(type) {
  path <- file.path(ne_dir, paste0("ne_10m_", type, ".gpkg"))
  if (!file.exists(path)) {
    ne_download(scale = 10, type = type, category = "physical",
                destdir = ne_dir, load = FALSE)
  }
  vect(path)
}

region <- ext(anolis) + 1   # degrees of margin around all Anolis ranges
land  <- load_ne("land")  |> crop(region) |> makeValid() |> aggregate()
lakes <- load_ne("lakes") |> crop(region) |> makeValid() |> aggregate()
land  <- erase(land, lakes)

# ---- remove water from each range -------------------------------------------
# land is a single dissolved polygon, so cropping keeps one feature per
# species and only the GARD attributes
anolis_land <- crop(anolis, land)
anolis_land <- anolis_land[!is.empty(anolis_land)]
anolis_land$land_area_km2 <- expanse(anolis_land, unit = "km")

lost <- setdiff(anolis$binomial, anolis_land$binomial)
if (length(lost) > 0) {
  message("No land left for: ", paste(lost, collapse = ", "))
}
dir.create(dirname(log_file), showWarnings = FALSE, recursive = TRUE)
write.csv(
  data.frame(binomial = lost,
             reason = rep("range entirely over water in Natural Earth 1:10m land",
                          length(lost))),
  log_file, row.names = FALSE
)

anolis_land <- anolis_land[order(anolis_land$binomial),
                           c("binomial", "TaxonID", "group", "family",
                             "gard_area_km2", "land_area_km2")]

writeVector(anolis_land, output_file, overwrite = TRUE)
message("Wrote ", nrow(anolis_land), " species to ", output_file)
