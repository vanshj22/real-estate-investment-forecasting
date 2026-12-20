# Methodology, Bug Audit & Reproducibility Notes

This document transparently separates the **original UNSW DATA9001 Assignment 2 coursework submission** from the **post-submission portfolio cleanup and statistical extensions** added for recruiter review.

---

## 1. Original Coursework Results (Faithfully Preserved)

The core OLS models in [`scripts/02_modeling_and_forecasting.R`](../scripts/02_modeling_and_forecasting.R) reproduce the submitted `A2-solution.pdf` metrics **exactly**:

| Model | Terms | R² | Adj. R² | AIC | BIC | In-Sample RMSE | RSE |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Model 1 (Linear)** | 5 | `0.6421` | `0.6389` | `11,535` | `11,560` | `$70,333` | `$70,720` |
| **Model 2 (Quadratic + Interactions)** | 7 | `0.6521` | `0.6475` | `11,526` | `11,559` | `$69,339` | `$69,875` |

The Bull-Case sensitivity scenario (`+5%` income, `-10%` unemployment, `+15%` population growth on top of `Projected_demographic.csv`) also reproduces the original top-pick prediction for **MONTROSE** (`$67,157 -> $354,912`, `+$287,755`, `+428.5%`) to the exact dollar.

---

## 2. Bugs & Discrepancies Fixed During Portfolio Cleanup

| Location (Original) | Issue Found | Fix Applied in This Repo |
| :--- | :--- | :--- |
| `lr_model.R:344` | `Price_change_percent = abs((Predicted - Actual) / Actual) * 100` masked negative predicted price drops as positive gains (**183 of 458 suburbs** are negative under Base Forecast!). | Removed `abs()` so negative implied price changes are preserved transparently. |
| `lr_model.R:578, 593` | Residual barplot legend swapped `"Over-predicted"` and `"Under-predicted"` (`lm` residuals are `Actual - Predicted`, so positive = under-predicted). | Replaced base-R `barplot()` with a diverging `ggplot2` chart (`fig08_top20_residuals.png`) with corrected sign labels. |
| `A2-solution.pdf` p.1 vs `EDA.Rmd:117` | Submitted report text stated the 1 missing value (`POINT LONSDALE` income) was imputed with the *median*, whereas `EDA.Rmd:117` actually used the **mean** (`$134,322.08`). | Kept `mean()` in `01_eda_and_cleaning.Rmd` for exact numerical reproducibility and corrected all documentation to accurately state **mean** for `POINT LONSDALE` and **median** (`$308,809.50`) for `MAFFRA`. |
| `EDA.Rmd:57, 130, 254` | Copy-paste label printed `"historical_data"` for `projected_data`; tautological `sum(is.na(x)) > sum(is.na(x))`; missing `library(corrplot)`. | Fixed all three and replaced with `stopifnot()` assertions + `results/data_quality_audit.csv`. |
| `lr_model.R:220-223, 457` | Dead `else if` branches referencing undefined `model_3`/`model_4`; missing `library(scales)`. | Removed dead branches and explicitly attached `library(scales)`. |
| `lr_model.Rmd:78, 145, 186` | Called `data(...)` instead of `data.frame(...)`, mismatched formula labels, coefficient vector length mismatch, and hardcoded `"61.5%"`. | Fixed in [`notebooks/03_model_experiments.Rmd`](../notebooks/03_model_experiments.Rmd) using `broom::glance()` + `tidyr::pivot_longer()`. |
| `plots/*.jpg` & `suburb_overlap.png` | Original `.jpg` files were mislabeled PNGs with cropped labels (`dable: MONTROSE`, `...priority_gr`, missing `%` on `428.5`), and `suburb_overlap.png` was a TIFF. | Regenerated all 8 figures as crisp 300-DPI PNGs via `ggsave()` + `ggrepel`. |

---

## 3. Post-Submission Portfolio Extensions (Explicitly Tagged)

To demonstrate production-grade R/`tidyverse` engineering and statistical rigor without altering the underlying coursework models, the following extensions were added:

1. **Idiomatic `tidyverse` refactoring:** `readr::read_csv()`/`write_csv()`, `stringr::str_detect()` pre-clean audit, `dplyr::across(ends_with("unemployment_rate"), abs)`, `case_when()` + `slice_max(..., by = Price_Tier)` (`dplyr` 1.1+), `forcats::fct_reorder()`, `purrr::imap_dfr()`, and `broom` (`glance`, `tidy`, `augment`).
2. **Formal Gauss-Markov testing:** Breusch–Pagan homoskedasticity (`lmtest::bptest`, `p = 0.302`), Shapiro–Wilk normality (`shapiro.test`, `W = 0.998, p = 0.892`), VIF collinearity (`car::vif`, all `1.01–1.26`), and Cook's distance (`max = 0.056`).
3. **10-Fold Cross-Validation (`set.seed(9001)`):** Confirms Model 2's out-of-sample advantage (`CV RMSE = $70,071 ± $7,258` vs. Model 1 `$70,706 ± $7,698`).
4. **95% Prediction Intervals & Commercial Decomposition:** Separated direct `Projected_demographic.csv` (**Base Forecast**) from the original `+5% / -10% / +15%` multipliers (**Bull-Case Sensitivity**) and decomposed implied upside into **Valuation Gap (`Fitted_2023 - Actual_2023`)** vs. **Fundamental Demographic Lift (`Predicted_Base - Fitted_2023`)** to expose low-base mean reversion on `MONTROSE`.

---

## 4. Environment & Exact Reproducibility

Verified on **R 4.5.3** (`tidyverse 2.0.0`, `dplyr 1.2.0`, `ggplot2 4.0.2`, `readr 2.2.0`, `tidyr 1.3.2`, `stringr 1.6.0`, `purrr 1.2.1`, `forcats 1.0.1`, `broom`, `scales`, `ggrepel`, `corrplot`, `gridExtra`, `lmtest`, `car`, `rmarkdown`).

```r
# 1. Install packages (one-time)
source("install_packages.R")

# 2. Run EDA & data cleaning (regenerates data/merged_cleaned_data.csv + fig01-fig03)
rmarkdown::render("notebooks/01_eda_and_cleaning.Rmd")

# 3. Run regression modeling, 10-fold CV, Gauss-Markov tests & forecasts (fig04-fig08 + results/*.csv)
source("scripts/02_modeling_and_forecasting.R")

# 4. Run exploratory log-linear & polynomial specification benchmark
rmarkdown::render("notebooks/03_model_experiments.Rmd")
```
