# ==============================================================================
# Real Estate Investment Forecasting — Regression Modeling, Diagnostics & Forecast
# UNSW DATA9001 (Coursework) + Post-Submission tidyverse & Statistical Polish
# ==============================================================================

library(tidyverse)  # dplyr, tidyr, readr, purrr, forcats, tibble, ggplot2
library(broom)      # tidy(), glance(), augment()
library(scales)     # label_dollar(), label_percent(), comma
library(ggrepel)    # non-overlapping chart annotations
library(gridExtra)  # multi-panel diagnostic & comparison grids
library(lmtest)     # Breusch-Pagan test (bptest)
library(car)        # Variance Inflation Factors (vif)

root_dir <- if (dir.exists("data")) "." else ".."
dir.create(file.path(root_dir, "figures"), showWarnings = FALSE, recursive = TRUE)
dir.create(file.path(root_dir, "results"), showWarnings = FALSE, recursive = TRUE)

# ------------------------------------------------------------------------------
# 1. Load Cleaned Data (readr::read_csv)
# ------------------------------------------------------------------------------
data <- read_csv(file.path(root_dir, "data", "merged_cleaned_data.csv"), show_col_types = FALSE)
cat("Loaded cleaned dataset:", nrow(data), "suburbs x", ncol(data), "columns\n\n")

# ------------------------------------------------------------------------------
# 2. Original Coursework OLS Models (Model 1 Linear vs. Model 2 Quadratic)
# ------------------------------------------------------------------------------
model_1 <- lm(
  Median_price_2023 ~
    Historical_population_growth +
    Historical_median_income +
    Historical_unemployment_rate +
    Historical_priority_growth_area,
  data = data
)

model_2 <- lm(
  Median_price_2023 ~
    poly(Historical_population_growth, 2) +
    Historical_unemployment_rate +
    Historical_priority_growth_area +
    Historical_unemployment_rate:Historical_population_growth +
    Historical_population_growth:Historical_priority_growth_area,
  data = data
)

models <- list(
  "Model 1 (Linear)"                   = model_1,
  "Model 2 (Quadratic + Interactions)" = model_2
)

# ------------------------------------------------------------------------------
# 3. Tidy Model Comparison (broom::glance + purrr::imap_dfr)
# ------------------------------------------------------------------------------
model_metrics <- imap_dfr(models, \(m, nm) {
  g <- glance(m)
  tibble(
    Model    = nm,
    Terms    = length(coef(m)),
    R2       = g$r.squared,
    Adj_R2   = g$adj.r.squared,
    AIC      = g$AIC,
    BIC      = g$BIC,
    RMSE     = sqrt(mean(residuals(m)^2)),
    RSE      = g$sigma,
    F_stat   = g$statistic,
    Model_p  = g$p.value
  )
}) |>
  mutate(
    Avg_Rank = (rank(-Adj_R2) + rank(AIC) + rank(BIC) + rank(RMSE)) / 4
  ) |>
  arrange(Avg_Rank)

cat("=== MODEL PERFORMANCE COMPARISON (IN-SAMPLE) ===\n")
print(model_metrics)
write_csv(model_metrics, file.path(root_dir, "results", "model_comparison.csv"))

# Coefficient table with 95% confidence intervals (broom::tidy)
model2_coefs <- tidy(model_2, conf.int = TRUE, conf.level = 0.95) |>
  mutate(
    Significance = case_when(
      p.value < 0.001 ~ "***",
      p.value < 0.01  ~ "**",
      p.value < 0.05  ~ "*",
      p.value < 0.10  ~ ".",
      TRUE            ~ "ns"
    )
  )

cat("\n=== MODEL 2 COEFFICIENTS (95% CI) ===\n")
print(model2_coefs)
write_csv(model2_coefs, file.path(root_dir, "results", "model2_coefficients.csv"))

# ------------------------------------------------------------------------------
# 4. Post-Submission Extension: Formal Gauss-Markov Tests & 10-Fold CV
# ------------------------------------------------------------------------------
aug_m2 <- augment(model_2, data = data)

gm_tests <- imap_dfr(models, \(m, nm) {
  bp  <- bptest(m)
  sw  <- shapiro.test(residuals(m))
  aug <- augment(m)
  tibble(
    Model                 = nm,
    Breusch_Pagan_Stat    = unname(bp$statistic),
    Breusch_Pagan_p       = bp$p.value,
    Shapiro_Wilk_W        = unname(sw$statistic),
    Shapiro_Wilk_p        = sw$p.value,
    Max_Cooks_D           = max(aug$.cooksd),
    High_Influence_Count  = sum(aug$.cooksd > (4 / nrow(data))),
    Max_Std_Residual      = max(abs(aug$.std.resid))
  )
})

vif_m1 <- tibble(
  Predictor = names(vif(model_1)),
  VIF       = as.numeric(vif(model_1))
)

cat("\n=== GAUSS-MARKOV ASSUMPTION TESTS ===\n")
print(gm_tests)
cat("\n=== MODEL 1 VIF (COLLINEARITY CHECK) ===\n")
print(vif_m1)
write_csv(gm_tests, file.path(root_dir, "results", "gauss_markov_tests.csv"))
write_csv(vif_m1, file.path(root_dir, "results", "model1_vif.csv"))

# Deterministic 10-fold cross-validation
set.seed(9001)
k_folds <- 10
cv_data <- data |>
  mutate(fold = sample(rep(seq_len(k_folds), length.out = n())))

run_cv_fold <- function(fold_id) {
  train_df <- filter(cv_data, fold != fold_id)
  test_df  <- filter(cv_data, fold == fold_id)

  m1 <- lm(formula(model_1), data = train_df)
  m2 <- lm(formula(model_2), data = train_df)

  pred1 <- predict(m1, newdata = test_df)
  pred2 <- predict(m2, newdata = test_df)

  tibble(
    Fold = fold_id,
    Model = c("Model 1 (Linear)", "Model 2 (Quadratic + Interactions)"),
    RMSE  = c(sqrt(mean((test_df$Median_price_2023 - pred1)^2)),
              sqrt(mean((test_df$Median_price_2023 - pred2)^2))),
    MAE   = c(mean(abs(test_df$Median_price_2023 - pred1)),
              mean(abs(test_df$Median_price_2023 - pred2))),
    R2_OOS = c(cor(test_df$Median_price_2023, pred1)^2,
               cor(test_df$Median_price_2023, pred2)^2)
  )
}

cv_folds <- map_dfr(seq_len(k_folds), run_cv_fold)
cv_summary <- cv_folds |>
  summarise(
    CV_RMSE_Mean = mean(RMSE),
    CV_RMSE_SD   = sd(RMSE),
    CV_MAE_Mean  = mean(MAE),
    CV_R2_Mean   = mean(R2_OOS),
    .by = Model
  ) |>
  arrange(CV_RMSE_Mean)

cat("\n=== 10-FOLD CROSS-VALIDATION (OUT-OF-SAMPLE) ===\n")
print(cv_summary)
write_csv(cv_summary, file.path(root_dir, "results", "cv_10fold_results.csv"))

# ------------------------------------------------------------------------------
# 5. Diagnostic & Fitted-vs-Actual Figures (ggplot2 + gridExtra)
# ------------------------------------------------------------------------------
# Editorial theme helper (Navy #0F2942, Teal #0E7C7B, Coral #D95D39, Amber #D99B26)
theme_editorial <- function(base_size = 11.5) {
  theme_classic(base_size = base_size) +
    theme(
      plot.title         = element_text(face = "bold", color = "#0F2942", size = base_size + 1.5),
      plot.subtitle      = element_text(color = "#475569", size = base_size - 1.5, margin = margin(b = 8)),
      axis.title         = element_text(color = "#1E293B", face = "bold", size = base_size - 0.8),
      axis.text          = element_text(color = "#475569"),
      axis.line          = element_line(color = "#CBD5E1"),
      axis.ticks         = element_line(color = "#CBD5E1"),
      panel.grid.major   = element_line(color = "#E2E8F0", linetype = "dashed", linewidth = 0.45),
      legend.title       = element_text(color = "#0F2942", face = "bold", size = base_size - 1.5),
      legend.text        = element_text(color = "#1E293B", size = base_size - 1.5),
      plot.background    = element_rect(fill = "white", color = NA),
      panel.background   = element_rect(fill = "white", color = NA)
    )
}

make_fitted_plot <- function(model, title_label) {
  df_plot <- augment(model)
  r2_val  <- glance(model)$r.squared

  ggplot(df_plot, aes(x = Median_price_2023, y = .fitted)) +
    geom_point(alpha = 0.52, color = "#0F2942", size = 1.65) +
    geom_abline(slope = 1, intercept = 0, color = "#D95D39", linetype = "dashed", linewidth = 0.95) +
    geom_smooth(method = "lm", se = TRUE, color = "#0E7C7B", fill = "#0E7C7B", alpha = 0.16, linewidth = 0.9) +
    scale_x_continuous(labels = label_dollar(scale = 1e-3, suffix = "K")) +
    scale_y_continuous(labels = label_dollar(scale = 1e-3, suffix = "K"), expand = expansion(mult = c(0.05, 0.12))) +
    annotate(
      "label",
      x = min(df_plot$Median_price_2023) + 0.16 * diff(range(df_plot$Median_price_2023)),
      y = max(df_plot$.fitted) - 0.04 * diff(range(df_plot$.fitted)),
      label = sprintf("R² = %.4f", r2_val),
      size = 3.7, fontface = "bold", color = "#0F2942", fill = "#F0F7FA", label.size = 0.35
    ) +
    labs(
      title = title_label,
      x     = "Actual 2023 Median Price (AUD)",
      y     = "Fitted 2023 Median Price (AUD)"
    ) +
    theme_editorial(11)
}

p_fit1 <- make_fitted_plot(model_1, "Model 1 — Linear Baseline")
p_fit2 <- make_fitted_plot(model_2, "Model 2 — Quadratic + Interactions")

g_fitted <- arrangeGrob(p_fit1, p_fit2, ncol = 2, top = "Fitted vs. Actual 2023 Median Apartment Prices (n = 458)")
ggsave(
  file.path(root_dir, "figures", "fig07_fitted_vs_actual.png"),
  plot = g_fitted, width = 10.5, height = 4.8, dpi = 300, bg = "white"
)

# 4-panel diagnostics for Model 2 (broom::augment)
diag_df <- augment(model_2) |>
  mutate(
    obs_order          = row_number(),
    sqrt_abs_std_resid = sqrt(abs(.std.resid))
  )

d1 <- ggplot(diag_df, aes(x = .fitted, y = .resid)) +
  geom_point(alpha = 0.52, color = "#0F2942", size = 1.45) +
  geom_smooth(method = "loess", se = FALSE, color = "#D95D39", linewidth = 0.95) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "#475569") +
  scale_x_continuous(labels = label_dollar(scale = 1e-3, suffix = "K")) +
  scale_y_continuous(labels = label_dollar(scale = 1e-3, suffix = "K")) +
  labs(title = "Residuals vs. Fitted", x = "Fitted Values", y = "Residuals") +
  theme_editorial(10.5)

d2 <- ggplot(diag_df, aes(sample = .std.resid)) +
  stat_qq(alpha = 0.52, color = "#0F2942", size = 1.45) +
  stat_qq_line(color = "#D95D39", linewidth = 0.95) +
  labs(title = "Normal Q-Q Plot", x = "Theoretical Quantiles", y = "Standardized Residuals") +
  theme_editorial(10.5)

d3 <- ggplot(diag_df, aes(x = .fitted, y = sqrt_abs_std_resid)) +
  geom_point(alpha = 0.52, color = "#0E7C7B", size = 1.45) +
  geom_smooth(method = "loess", se = FALSE, color = "#D95D39", linewidth = 0.95) +
  scale_x_continuous(labels = label_dollar(scale = 1e-3, suffix = "K")) +
  labs(title = "Scale-Location (Homoskedasticity)", x = "Fitted Values", y = "sqrt(|Std. Residuals|)") +
  theme_editorial(10.5)

d4 <- ggplot(diag_df, aes(x = obs_order, y = .cooksd)) +
  geom_col(fill = "#0E7C7B", alpha = 0.82, width = 0.8) +
  geom_hline(yintercept = 4 / nrow(diag_df), linetype = "dashed", color = "#D95D39", linewidth = 0.85) +
  labs(title = "Cook's Distance (Influential Suburbs)", x = "Observation Index", y = "Cook's Distance") +
  theme_editorial(10.5)

g_diag <- arrangeGrob(d1, d2, d3, d4, ncol = 2, top = "Regression Diagnostics — Model 2 (Quadratic + Interactions)")
ggsave(
  file.path(root_dir, "figures", "fig04_model2_diagnostics.png"),
  plot = g_diag, width = 10.0, height = 7.2, dpi = 300, bg = "white"
)

# ------------------------------------------------------------------------------
# 6. Forecasting: Base Projected Data (95% PI) vs. Original Bull-Case Scenario
#    PLUS Commercial Decomposition: Valuation Gap vs. Marginal Demographic Growth
# ------------------------------------------------------------------------------
selected_model <- model_2

# 6A. Base Forecast: direct Projected_demographic.csv features (strictly faithful to brief)
base_future <- data |>
  select(
    Suburb_name,
    Median_price_2023,
    Historical_population_growth    = Projected_population_growth,
    Historical_median_income        = Projected_median_income,
    Historical_unemployment_rate    = Projected_unemployment_rate,
    Historical_priority_growth_area = Projected_priority_growth_area
  )

base_pi <- as_tibble(predict(selected_model, newdata = base_future, interval = "prediction", level = 0.95))

base_forecast <- data |>
  mutate(
    Fitted_2023              = fitted(selected_model),
    Predicted_Base           = base_pi$fit,
    PI_Lower_95              = base_pi$lwr,
    PI_Upper_95              = base_pi$upr,
    # Total implied upside from actual 2023 price (NO abs() bug!)
    Total_Upside_Dollar      = Predicted_Base - Median_price_2023,
    Total_Upside_Pct         = (Total_Upside_Dollar / Median_price_2023) * 100,
    # Commercial decomposition:
    # 1) Valuation Gap = Fitted_2023 - Actual_2023 (mean-reversion / undervaluation signal)
    Valuation_Gap_Dollar     = Fitted_2023 - Median_price_2023,
    # 2) Fundamental Growth = Predicted_Base - Fitted_2023 (pure demographic-driven lift)
    Fundamental_Lift_Dollar  = Predicted_Base - Fitted_2023,
    Fundamental_Lift_Pct     = (Fundamental_Lift_Dollar / Fitted_2023) * 100,
    Price_Tier = case_when(
      Median_price_2023 <= quantile(Median_price_2023, 1/3) ~ "Affordable (Bottom 33%)",
      Median_price_2023 <= quantile(Median_price_2023, 2/3) ~ "Mid-Range (Middle 33%)",
      TRUE                                                  ~ "Premium (Top 33%)"
    ),
    Priority_Label = if_else(Projected_priority_growth_area == 1, "Priority Growth Area", "Regular Area")
  )

# Export top 20 by Total Upside % and top 20 by Fundamental Lift $
base_top20_upside <- base_forecast |>
  arrange(desc(Total_Upside_Pct)) |>
  slice_head(n = 20)

base_top20_fundamental <- base_forecast |>
  arrange(desc(Fundamental_Lift_Dollar)) |>
  slice_head(n = 20)

write_csv(base_top20_upside, file.path(root_dir, "results", "base_forecast_top20_upside.csv"))
write_csv(base_top20_fundamental, file.path(root_dir, "results", "base_forecast_top20_fundamental.csv"))

# 3-tier shortlist using modern dplyr 1.1+ slice_max(..., by = Price_Tier)
tier_shortlist <- base_forecast |>
  slice_max(Total_Upside_Pct, n = 1, by = Price_Tier) |>
  select(
    Price_Tier, Suburb_name, Median_price_2023, Fitted_2023, Predicted_Base,
    PI_Lower_95, PI_Upper_95, Total_Upside_Pct, Valuation_Gap_Dollar,
    Fundamental_Lift_Dollar, Priority_Label
  ) |>
  arrange(Median_price_2023)

cat("\n=== BASE FORECAST: 3-TIER SHORTLIST (DIRECT PROJECTED DATA, 95% PI) ===\n")
print(tier_shortlist)
write_csv(tier_shortlist, file.path(root_dir, "results", "tier_shortlist.csv"))

cat("\n=== BASE FORECAST: TOP 10 BY PURE FUNDAMENTAL DEMOGRAPHIC LIFT ($) ===\n")
print(
  base_top20_fundamental |>
    select(Suburb_name, Median_price_2023, Fitted_2023, Predicted_Base, Fundamental_Lift_Dollar, Fundamental_Lift_Pct, Priority_Label) |>
    slice_head(n = 10)
)

# 6B. Bull-Case Sensitivity Scenario (reproduces original lr_model.R:316-335 multipliers)
bull_future <- data |>
  mutate(
    Bull_income = Projected_median_income * 1.05,
    Bull_unemp  = Projected_unemployment_rate * 0.90,
    Bull_pop    = Projected_population_growth * 1.15
  ) |>
  select(
    Suburb_name,
    Median_price_2023,
    Historical_population_growth    = Bull_pop,
    Historical_median_income        = Bull_income,
    Historical_unemployment_rate    = Bull_unemp,
    Historical_priority_growth_area = Projected_priority_growth_area
  )

bull_pi <- as_tibble(predict(selected_model, newdata = bull_future, interval = "prediction", level = 0.95))

bull_scenario <- data |>
  mutate(
    Predicted_Bull    = bull_pi$fit,
    Bull_PI_Lower_95  = bull_pi$lwr,
    Bull_PI_Upper_95  = bull_pi$upr,
    Bull_Upside_Dollar = Predicted_Bull - Median_price_2023,
    Bull_Upside_Pct    = (Bull_Upside_Dollar / Median_price_2023) * 100,
    Priority_Label     = if_else(Projected_priority_growth_area == 1, "Priority Growth Area", "Regular Area")
  ) |>
  arrange(desc(Bull_Upside_Pct))

write_csv(slice_head(bull_scenario, n = 20), file.path(root_dir, "results", "bull_scenario_top20.csv"))

cat("\n=== BULL-CASE SENSITIVITY (+15% POP / -10% UNEMP / +5% INC) — TOP 5 ===\n")
print(
  bull_scenario |>
    select(Suburb_name, Median_price_2023, Predicted_Bull, Bull_Upside_Dollar, Bull_Upside_Pct, Priority_Label) |>
    slice_head(n = 5)
)

# Check how many suburbs have negative predicted upside under Base Forecast (proving why abs() was a bug)
cat(
  "\nSuburbs with negative implied price change (Base Forecast):",
  sum(base_forecast$Total_Upside_Dollar < 0), "of", nrow(base_forecast), "\n"
)

# ------------------------------------------------------------------------------
# 7. Commercial Recommendation Figures (fig05 & fig06)
# ------------------------------------------------------------------------------
top10_base <- base_forecast |>
  slice_max(Total_Upside_Pct, n = 10) |>
  mutate(Suburb_name = fct_reorder(Suburb_name, Total_Upside_Pct))

p_top10 <- ggplot(top10_base, aes(x = Suburb_name, y = Total_Upside_Pct, fill = Priority_Label)) +
  geom_col(alpha = 0.92, width = 0.72) +
  geom_text(
    aes(label = sprintf("+%.1f%%  ($%sK -> $%sK)",
                        Total_Upside_Pct,
                        round(Median_price_2023 / 1e3),
                        round(Predicted_Base / 1e3))),
    hjust = -0.05, size = 3.1, fontface = "bold", color = "#1E293B"
  ) +
  coord_flip() +
  scale_y_continuous(expand = expansion(mult = c(0, 0.44)), labels = \(x) paste0(x, "%")) +
  scale_fill_manual(
    values = c("Regular Area" = "#0F2942", "Priority Growth Area" = "#D95D39"),
    name   = NULL
  ) +
  labs(
    title    = "Top 10 Suburbs by Implied Next-Year Upside (Base Projected Data)",
    subtitle = "Driven largely by mean reversion on low-base suburbs (Montrose $67K -> $270K); see fundamental lift analysis",
    x        = NULL,
    y        = "Implied Price Change vs. 2023 Actual (%)"
  ) +
  theme_editorial(11.5) +
  theme(
    legend.position      = "top",
    legend.justification = "left"
  )

ggsave(
  file.path(root_dir, "figures", "fig05_top10_forecast.png"),
  plot = p_top10, width = 9.6, height = 5.4, dpi = 300, bg = "white"
)

# Price segment scatter with ggrepel (fixes clipped "dable: MONTROSE" & shows real sign!)
p_segments <- ggplot(base_forecast, aes(x = Median_price_2023, y = Total_Upside_Pct)) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "#94A3B8", linewidth = 0.75) +
  geom_point(aes(color = Projected_population_growth), alpha = 0.65, size = 2.0) +
  geom_smooth(method = "loess", se = TRUE, color = "#D95D39", fill = "#D95D39", alpha = 0.14, linewidth = 0.95) +
  geom_point(
    data = tier_shortlist,
    aes(x = Median_price_2023, y = Total_Upside_Pct),
    shape = 21, size = 4.6, stroke = 1.6, color = "#0F2942", fill = "#D99B26"
  ) +
  geom_label_repel(
    data = tier_shortlist,
    aes(
      x = Median_price_2023, y = Total_Upside_Pct,
      label = sprintf("%s: %s (+%.1f%%)", str_extract(Price_Tier, "^[^ ]+"), Suburb_name, Total_Upside_Pct)
    ),
    size = 3.2, fontface = "bold", color = "#0F2942", fill = "#FFF7F5",
    box.padding = 0.6, point.padding = 0.4, nudge_y = 28
  ) +
  scale_x_continuous(labels = label_dollar(scale = 1e-3, suffix = "K")) +
  scale_y_continuous(labels = \(x) paste0(x, "%"), expand = expansion(mult = c(0.06, 0.16))) +
  scale_color_gradientn(colours = c("#CBD5E1", "#0E7C7B", "#0F2942"), name = "Projected Pop.\nGrowth (%)") +
  labs(
    title    = "2023 Baseline Price vs. Implied Next-Year Return by Price Segment",
    subtitle = "Low-base suburbs show largest % reversion; 183 of 458 suburbs carry negative implied change",
    x        = "Current Median Apartment Price (2023, AUD)",
    y        = "Implied Price Change (%)"
  ) +
  theme_editorial(11.5)

ggsave(
  file.path(root_dir, "figures", "fig06_price_vs_return_segments.png"),
  plot = p_segments, width = 9.4, height = 5.5, dpi = 300, bg = "white"
)

# Corrected diverging residual barplot (replaces base-R barplot with inverted legend!)
top20_resid <- aug_m2 |>
  mutate(
    Abs_Resid = abs(.resid),
    Error_Type = if_else(.resid > 0, "Under-predicted (Actual > Fitted)", "Over-predicted (Actual < Fitted)")
  ) |>
  slice_max(Abs_Resid, n = 20) |>
  mutate(Suburb_name = fct_reorder(Suburb_name, .resid))

p_resid <- ggplot(top20_resid, aes(x = Suburb_name, y = .resid, fill = Error_Type)) +
  geom_col(alpha = 0.9, width = 0.72) +
  geom_hline(yintercept = 0, color = "#0F2942", linewidth = 0.75) +
  coord_flip() +
  scale_y_continuous(labels = label_dollar(scale = 1e-3, suffix = "K")) +
  scale_fill_manual(
    values = c(
      "Under-predicted (Actual > Fitted)" = "#0E7C7B",
      "Over-predicted (Actual < Fitted)"  = "#D95D39"
    ),
    name = NULL
  ) +
  labs(
    title    = "Model 2 Residual Analysis — Top 20 Suburbs by Absolute Error",
    subtitle = "Positive residual = Actual > Fitted (under-predicted); Negative = Actual < Fitted (over-predicted)",
    x        = NULL,
    y        = "Residual (Actual - Fitted, AUD)"
  ) +
  theme_editorial(11) +
  theme(
    legend.position      = "top",
    legend.justification = "left"
  )

ggsave(
  file.path(root_dir, "figures", "fig08_top20_residuals.png"),
  plot = p_resid, width = 9.2, height = 5.6, dpi = 300, bg = "white"
)

cat("\nAll modeling tables and figures exported successfully.\n")
