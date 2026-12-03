# How elevational limits change the climates experienced by *Anolis* lizards

This repository contains the code and data for our project on how restricting the range of each *Anolis* species to its elevational limits changes the climate it experiences. We compare the whole range with the range trimmed by a general database (SquamBase), an expert database (Poe 2025) and citizen-science data (iNaturalist).

The project documentation is a website that walks through every analysis. Please begin at the [**Start Here**](https://kstone753.github.io/anolis_elevational_limits/) page, which describes the project, how the website is organized, and the datasets included in this repository.

If you have cloned this repository, the same page is available offline at `docs/index.html`. `PROCESSING.md` describes how the processed data in `data/` are built, what is lost at each step, and how to get the raw data.

**Contact**: Katie Stone and Guillermo Garcia-Costoya

## Working on the website

The website is built with [Quarto](https://quarto.org). Each page is a `.qmd` file in the root of the repository, and Quarto turns them into the HTML files in `docs/`, which GitHub Pages publishes.

| File or folder | What it is |
|---|---|
| `_quarto.yml` | Website settings: the pages in the navigation bar, the theme, and options shared by every page |
| `index.qmd` | The Start Here page |
| `elevational-limits.qmd`, `climate-experienced.qmd` | The vignettes |
| `docs/` | The rendered website. Do not edit by hand; Quarto rewrites it |
| `raw_data/` | Inputs. Only the small ones (iNaturalist observations, Poe limits) are in git; the large ones (GARD, SquamBase, WorldClim) are gitignored |
| `data/` | Processed data built by the vignettes, and logs of what was dropped. All in git |
| `notes/` | Working notes and practice scripts. Not part of the website |

### Day-to-day steps

1. Open `anolis_elevational_limits.Rproj` in RStudio, so that every path is relative to the project root.
2. Edit a `.qmd` page. To add a new page, create a new `.qmd` file and add it to the `navbar` in `_quarto.yml`.
3. To see your changes, click **Render** in RStudio, or run `quarto preview` in the Terminal tab; the preview updates every time you save.
4. When you are happy with the changes, run `quarto render` in the Terminal tab. This rebuilds the whole website in `docs/`.
5. Commit **both** the `.qmd` files and the `docs/` folder, and push. The website updates a minute or two later.

### Rules for code chunks

- Give every chunk a short label and a description, which is what readers see on the folded "Code" button:

  ````
  ```{r plot-limit-shifts}
  #| code-summary: "Plot how the lower and upper limits shift with the source"
  ```
  ````

- If a chunk needs the large files in `raw_data/` (GARD, SquamBase, WorldClim), or writes files to `data/`, add `eval = params$run_pipeline` to the chunk header and start the chunk with a `## Note:` comment that says why and where its output is saved. Other people (and GitHub) do not have the large raw data, and rendering the website must never change the processed data.
- To show results, read the saved files in `data/` in a separate chunk, as the existing pages do.
- Figure options (`fig-width`, `fig-height`, `fig-align`) go in `#|` lines at the top of the chunk.

### Rebuilding the data

All the processing code lives in the vignettes. Each vignette has a `run_pipeline` parameter that is `false` by default, so a normal render only reads `data/`. To rebuild `data/` from the raw data, put the large inputs in `raw_data/` (or symlink them there; see `PROCESSING.md`, "Getting the raw data") and run, in this order:

```sh
quarto render elevational-limits.qmd -P run_pipeline:true
quarto render climate-experienced.qmd -P run_pipeline:true
```

Then run `quarto render` once more to rebuild the whole website.

### Publishing settings (once)

In the GitHub repository, go to **Settings → Pages**, choose **Deploy from a branch**, and select the `main` branch and the `/docs` folder.
