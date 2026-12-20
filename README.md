# Real Estate Investment Forecasting (Victoria, Australia)

[![Origin](https://img.shields.io/badge/Origin-UNSW%20Coursework%20(DATA9001)-0F2942?style=for-the-badge)](#project-scope)
[![2-Page Case Study](https://img.shields.io/badge/2--Page%20Case%20Study-Executive%20PDF-D95D39?style=for-the-badge)](docs/report.pdf)
[![R + tidyverse](https://img.shields.io/badge/Stack-R%20%7C%20tidyverse%20%7C%20broom-1A85FF?style=for-the-badge)](#r--tidyverse-workflow)
[![Dataset](https://img.shields.io/badge/Dataset-Included%20(458%20Suburbs)-2F855A?style=for-the-badge)](data/README.md)

### 📄 [Read the 2-Page Case Study (`docs/report.pdf`)](docs/report.pdf) &nbsp;|&nbsp; 🧹 [EDA & tidyverse Cleaning (`01_eda_and_cleaning.Rmd`)](notebooks/01_eda_and_cleaning.Rmd) &nbsp;|&nbsp; 📈 [Modeling & CV Script (`02_modeling_and_forecasting.R`)](scripts/02_modeling_and_forecasting.R) &nbsp;|&nbsp; 🔍 [Methodology & Audit Notes](docs/methodology_and_audit.md)

[![2-Page Executive Summary Preview](figures/writeup_preview.png)](docs/report.pdf)

**Statistical apartment price modeling and suburb-level investment forecasting across 458 Victorian suburbs in R (`tidyverse`).** Combining multi-source apartment price, historical demographic, and projected demographic tables, this project cleans injected raw-data anomalies via a vectorized `tidyverse` pipeline, benchmarks Linear vs. Quadratic+Interaction OLS specifications with formal Gauss-Markov tests and 10-fold cross-validation, and translates out-of-sample projections (with 95% prediction intervals) into tiered commercial recommendations—explicitly separating **low-base mean reversion** from **fundamental demographic growth**.

---

## At-a-Glance Results

| Metric | Verified Result | Context & Nuance |
| :--- | :--- | :--- |
| **Dataset Coverage** | **458 Victorian suburbs** | 3 multi-source CSV tables (`100%` 1:1 join overlap); `1` non-numeric typo, `1` NA, `1` 10× outlier, `22` negative unemployment rates cleaned |
| **Best Model Fit (`Model 2`)** | **Adj. R² = 0.6475** (`R² = 0.6521`) | In-sample `RMSE = $69,339`, `AIC = 11,526`, `BIC = 11,559` vs. Linear `Model 1` (`Adj. R² = 0.6389`, `RMSE = $70,333`) |
| **10-Fold Cross-Validation** | **CV RMSE = $70,071 ± $7,258** | Outperforms Linear baseline (`$70,706 ± $7,698`); gain comes from significant concave `poly(Pop_Growth, 2)` (`p = 3.9e-4`) |
| **Gauss-Markov Assumptions** | **All Passed** | Breusch–Pagan `p = 0.302` (homoskedastic), Shapiro–Wilk `W = 0.998, p = 0.892` (normal), `Model 1` VIF `1.01–1.26`, max Cook's D `0.056` |
| **Top Balanced Commercial Pick** | **Albert Park** (`Mid-Range, Priority`) | `$317.8K -> $461.5K` (`+45.2%`, 95% PI `$321K–$602K`); **#3 state-wide in pure fundamental lift (`+$27.5K`)** |
| **Key Commercial Caveat** | **Montrose mean-reversion effect** | `#1` headline upside (`+301.8%` Base / `+428.5%` Bull), **but 95.5% (`+$193.7K`) is Valuation Gap** from a `$67K` baseline vs. only `+$9.0K` fundamental lift |

---

## Project Scope

Originally developed for **UNSW Sydney DATA9001 — Fundamentals of Data Science (Assignment 2, T2 2025)**. To make this repository recruiter-ready while maintaining complete transparency:
- **Faithfully preserved coursework core:** Exact `Model 1` (`R² = 0.6421`) and `Model 2` (`R² = 0.6521`) specifications, `458`-suburb cleaning rules, and Bull-Case sensitivity reconciliation (`Montrose $67.2K -> $354.9K`).
- **Explicitly tagged post-submission polish:** Idiomatic `tidyverse` cleanup (`readr`, `stringr`, `across()`, `case_when()`, `slice_max(.by)`, `forcats`, `broom`, `ggrepel`), bug fixes (removing an `abs()` bug that masked 183 negative-change suburbs and fixing an inverted residual legend), formal Gauss-Markov tests, 10-fold CV, 95% prediction intervals, and the Valuation Gap vs. Fundamental Lift decomposition. Full changelog in [`docs/methodology_and_audit.md`](docs/methodology_and_audit.md).

---

## R & `tidyverse` Workflow

```mermaid
flowchart LR
    A["3 Raw Suburb CSVs<br/>458 suburbs each (100% overlap)"] --> B["tidyverse Audit & ETL<br/>readr::read_csv | stringr::str_detect<br/>dplyr::left_join | readr::parse_number<br/>dplyr::mutate + across()"]
    B --> C["EDA & Driver Discovery<br/>ggplot2 | forcats | ggrepel | corrplot"]
    C --> D["OLS Modeling & Diagnostics<br/>Model 1 vs Model 2 | broom::glance/tidy<br/>10-Fold CV + Breusch-Pagan / VIF"]
    D --> E["Forecast & Commercial Strategy<br/>Base Projected Forecast (95% PI)<br/>Valuation Gap vs Fundamental Lift"]
```

### Exact `tidyverse` Packages & Verbs Used

| Package | Core Functions Used in Repo | Role in Pipeline |
| :--- | :--- | :--- |
| **`readr`** | `read_csv()`, `write_csv()`, `parse_number()` | Type-safe ingestion and stripping corrupted text characters (`"309334x"` -> `309334`) |
| **`stringr`** | `str_detect()`, `str_extract()` | Programmatic pre-clean anomaly detection and clean price-tier label formatting |
| **`dplyr`** | `left_join()`, `filter()`, `mutate()`, `if_else()`, `across()`, `case_when()`, `select()`, `arrange()`, `summarise(.by)`, `slice_max(..., by = ...)` | 3-table suburb join, vectorized `abs()` unemployment fix, IQR outlier handling, 10-fold CV aggregation, and 3-tier shortlist selection |
| **`tidyr`** | `pivot_longer()` | Reshaping wide distributions and multi-model goodness-of-fit tables for grouped `ggplot2` visualization |
| **`purrr`** | `imap_dfr()`, `map_dfr()` | Functional mapping over raw tables (audit summary), candidate `lm` objects (`broom::glance`), and 10 CV folds |
| **`forcats`** | `fct_reorder()` | Clean monotonic ordering of suburb bar charts and diverging residual plots |
| **`ggplot2`** (+ `ggrepel`, `scales`) | `ggplot()`, `geom_point()`, `geom_smooth()`, `geom_col()`, `stat_qq()`, `geom_label_repel()`, `label_dollar()` | Publication-grade EDA, 4-panel OLS diagnostics, and segment-highlighted recommendation charts |
| **`broom`** *(tidymodels companion)* | `glance()`, `tidy(conf.int = TRUE)`, `augment()` | Turning `lm` objects into tidy comparison tibbles, 95% CI coefficient tables, and Cook's distance diagnostics |

### Representative Code Excerpts

**1. Vectorized `tidyverse` Data-Quality Remediation (`notebooks/01_eda_and_cleaning.Rmd`):**
```r
final_data <- apartments_raw |>
  left_join(historical_raw, by = "Suburb_name") |>
  left_join(projected_raw, by = "Suburb_name") |>
  mutate(
    Median_price_2023 = parse_number(Median_price_2023),
    Historical_median_income = if_else(
      is.na(Historical_median_income),
      mean(Historical_median_income, na.rm = TRUE),
      Historical_median_income
    ),
    Median_price_2023 = if_else(
      Suburb_name == "MAFFRA",
      median(Median_price_2023, na.rm = TRUE),
      Median_price_2023
    ),
    across(ends_with("unemployment_rate"), abs)
  )
```

**2. Functional Model Comparison & 3-Tier Shortlist (`scripts/02_modeling_and_forecasting.R`):**
```r
model_metrics <- imap_dfr(models, \(m, nm) {
  g <- glance(m)
  tibble(Model = nm, R2 = g$r.squared, Adj_R2 = g$adj.r.squared,
         AIC = g$AIC, BIC = g$BIC, RMSE = sqrt(mean(residuals(m)^2)))
})

tier_shortlist <- base_forecast |>
  slice_max(Total_Upside_Pct, n = 1, by = Price_Tier)
```

---

## Data-Quality Audit & Exploratory Findings

| Issue Audited (`results/data_quality_audit.csv`) | Affected Rows | Example | Exact Fix |
| :--- | :---: | :--- | :--- |
| Non-numeric character in price | 1 | `NORLANE: "309334x"` | `readr::parse_number()` -> `$309,334` |
| Missing historical median income | 1 | `POINT LONSDALE: NA` | `dplyr::if_else()` -> mean (`$134,322.08`) |
| Extreme 10× price outlier (IQR rule) | 1 | `MAFFRA: $4,202,660` | `dplyr::if_else()` -> median (`$308,809.50`) |
| Negative unemployment rates (Hist / Proj) | 22 / 22 | `TATURA: -3.05%`, `FRANKSTON: -2.01%` | `mutate(across(ends_with("unemployment_rate"), abs))` |

![Correlation Matrix](figures/fig01_correlation_matrix.png)
![Unemployment vs Population Growth by Priority Zone](figures/fig02_unemp_vs_pop_priority.png)
![Top 20 Suburbs by Historical Population Growth](figures/fig03_top20_pop_growth.png)

- **Population growth is the primary driver (`r = 0.6366`):** `Historical_median_income` has negligible linear correlation with apartment prices (`r = -0.02`) and was excluded from `Model 2`.
- **Priority-zone separation:** Non-priority suburbs average higher population growth across unemployment levels, while priority growth areas command a significant price premium once population growth is held constant.

---

## Model Comparison, 10-Fold CV & Gauss-Markov Diagnostics

| Model | Terms | R² | Adj. R² | AIC | BIC | In-Sample RMSE | 10-Fold CV RMSE | CV MAE |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Model 2 (Quadratic + Interactions)** | 7 | **0.6521** | **0.6475** | **11,526** | **11,559** | **$69,339** | **$70,071 ± $7,258** | **$56,778** |
| **Model 1 (Linear Baseline)** | 5 | 0.6421 | 0.6389 | 11,535 | 11,560 | $70,333 | $70,706 ± $7,698 | $57,053 |

### `Model 2` Coefficient Significance (`broom::tidy`, 95% CI)

| Term | Estimate | Std. Error | t-stat | p-value | Interpretation |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `(Intercept)` | `$369,369` | `$6,911` | `53.45` | `< 1e-100 ***` | Baseline fitted price level |
| `poly(Pop_Growth, 2)1` | `+$2,333,004` | `$149,975` | `15.56` | `5.43e-44 ***` | Dominant positive driver of apartment prices |
| `poly(Pop_Growth, 2)2` | `-$327,162` | `$91,483` | `-3.58` | `3.86e-04 ***` | Significant concave diminishing returns at high growth |
| `Historical_unemployment_rate` | `-$12,650` | `$4,799` | `-2.64` | `0.0087 **` | Higher unemployment significantly depresses prices |
| `Historical_priority_growth_area` | `+$177,795` | `$40,372` | `4.40` | `1.33e-05 ***` | Significant government priority-zone premium |
| `Unemp : Pop_Growth` | `-$127` | `$974` | `-0.13` | `0.8966 (ns)` | Not statistically significant |
| `Priority : Pop_Growth` | `-$9,359` | `$9,335` | `-1.00` | `0.3166 (ns)` | Not statistically significant (explains near-flat BIC) |

![Fitted vs Actual](figures/fig07_fitted_vs_actual.png)
![Model 2 Diagnostics](figures/fig04_model2_diagnostics.png)
![Top 20 Suburbs by Residual Error](figures/fig08_top20_residuals.png)

- **Gauss-Markov validation:** Breusch–Pagan (`BP = 7.20, p = 0.302`) confirms homoskedasticity; Shapiro–Wilk (`W = 0.998, p = 0.892`) confirms residual normality; `Model 1` VIFs (`1.01–1.26`) rule out multicollinearity; max Cook's distance (`0.056`) shows no extreme leverage distortion.

---

## Next-Year Investment Recommendations & Mean-Reversion Caveat

![Top 10 Suburbs by Base Forecast Upside](figures/fig05_top10_forecast.png)
![2023 Baseline Price vs Implied Return by Segment](figures/fig06_price_vs_return_segments.png)

### 3-Tier Shortlist (Direct `Projected_demographic.csv` Base Forecast, 95% Prediction Intervals)

| Price Tier | Top Suburb | 2023 Actual | Base Forecast [95% PI] | Valuation Gap (`Fit - Act`) | Fundamental Lift (`Pred - Fit`) | Zone |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| **Affordable (Bottom 33%)** | **MONTROSE** | `$67,157` | `$269,827` [`$132K–$408K`] | `+$193,652` | `+$9,018` (`+3.5%`) | Regular |
| **Mid-Range (Middle 33%)** | **ALBERT PARK** | `$317,800` | `$461,470` [`$321K–$602K`] | `+$116,198` | **`+$27,472` (`+6.3%`)** | Priority |
| **Premium (Top 33%)** | **KINGSBURY** | `$379,990` | `$506,471` [`$367K–$646K`] | `+$103,976` | `+$22,504` (`+4.7%`) | Regular |

> **Why decomposing Valuation Gap vs. Fundamental Lift matters:**
> Under raw `%` return, **Montrose** ranks #1 (`+301.8%` Base; `+428.5%` / `$354.9K` under the original Bull-Case `+15% pop / -10% unemp / +5% income` sensitivity). However, **95.5% (`$193.7K`)** of that implied jump is mean reversion from an anomalously low `$67K` 2023 price, while pure demographic-driven lift is only `+$9.0K`. Conversely, **Albert Park** (`#3` in pure fundamental lift at `+$27.5K`, Priority Growth Area) and **Mildura** (`#2` fundamental lift at `+$27.7K`, Affordable) combine undervaluation with genuine projected demographic momentum. Note also that **183 of 458 suburbs (40.0%)** carry negative implied price changes under the Base Forecast (now visible after removing the original `abs()` bug).

---

## Reproducibility

```bash
git clone https://github.com/vanshj22/real-estate-investment-forecasting.git
cd real-estate-investment-forecasting
```

```r
source("install_packages.R")
rmarkdown::render("notebooks/01_eda_and_cleaning.Rmd")
source("scripts/02_modeling_and_forecasting.R")
rmarkdown::render("notebooks/03_model_experiments.Rmd")
```

All generated CSV summaries are saved under [`results/`](results/) and all figures under [`figures/`](figures/).
