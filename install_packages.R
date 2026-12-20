# Install all R packages required to reproduce the analysis, figures, and PDF report.
required_packages <- c(
  "tidyverse",   # dplyr, tidyr, readr, stringr, purrr, forcats, tibble, ggplot2
  "broom",       # tidy model summaries, confidence intervals, and diagnostics
  "scales",      # dollar and percent axis formatting
  "ggrepel",     # non-overlapping text labels in ggplot2
  "corrplot",    # correlation heatmap
  "gridExtra",   # multi-panel diagnostic layouts
  "lmtest",      # Breusch-Pagan heteroskedasticity test
  "car",         # Variance Inflation Factors (VIF)
  "plotly",      # interactive EDA scatter plot
  "rmarkdown",   # R Markdown rendering
  "knitr"        # tables and report compilation
)

missing_packages <- setdiff(required_packages, rownames(installed.packages()))
if (length(missing_packages) > 0) {
  install.packages(missing_packages, repos = "https://cloud.r-project.org")
} else {
  message("All required packages are already installed.")
}
