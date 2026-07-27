# =============================================================================
# 05_figures.R — Diagnostic figures (descriptive EDA only this pass).
#
# Palette/theme per the `dataviz` skill's validated default palette
# (references/palette.md): sequential = one hue (blue) for magnitude;
# chart chrome (ink/gridlines/muted) from the same reference. This project
# has no prior ggplot theme (Figures/ was empty) — theme_custom() defined
# here is the first one, reusable by future scripts.
# =============================================================================

if (!exists("county_month", inherits = FALSE) || !exists("restaurant_panel", inherits = FALSE)) {
  stop("05_figures.R: county_month/restaurant_panel missing. Run 00_run_all.R (not this script directly).")
}
if (!exists("OUT_DIR", inherits = FALSE)) {
  stop("05_figures.R: OUT_DIR missing. Run 00_run_all.R (not this script directly).")
}

if (!requireNamespace("ggplot2", quietly = TRUE)) {
  stop(
    "05_figures.R: 'ggplot2' is required for figure generation and is not installed.\n",
    "Install with: install.packages('ggplot2')\n",
    "The pipeline will not silently fall back to base-R plots."
  )
}
library(ggplot2)
suppressPackageStartupMessages(library(dplyr))

has_svg   <- requireNamespace("svglite", quietly = TRUE)
has_cairo <- tryCatch(capabilities("cairo"), error = function(e) FALSE)
pdf_device <- if (has_cairo) grDevices::cairo_pdf else grDevices::pdf

fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

# ---- Project palette (dataviz skill's validated default; see
# .claude references / explorations/theory-model session for provenance) ----
color_ink        <- "#0b0b0b"
color_ink_muted  <- "#898781"
color_gridline   <- "#e1e0d9"
color_blue       <- "#2a78d6"   # sequential hue, single-series magnitude
color_blue_dark  <- "#184f95"

theme_custom <- function(base_size = 14) {
  theme_minimal(base_size = base_size) +
    theme(
      text = element_text(color = color_ink),
      plot.title = element_text(face = "bold", color = color_ink, size = rel(1.05)),
      plot.subtitle = element_text(color = color_ink_muted, size = rel(0.85)),
      plot.caption = element_text(color = color_ink_muted, size = rel(0.7), hjust = 0),
      axis.title = element_text(color = color_ink_muted, size = rel(0.9)),
      axis.text = element_text(color = color_ink_muted),
      panel.grid.major = element_line(color = color_gridline, linewidth = 0.3),
      panel.grid.minor = element_blank(),
      legend.position = "bottom",
      legend.title = element_blank()
    )
}

save_fig <- function(p, name, width = 6.5, height = 4) {
  pdf_path <- file.path(fig_dir, paste0(name, ".pdf"))
  png_path <- file.path(fig_dir, paste0(name, ".png"))
  ggsave(pdf_path, p, width = width, height = height, device = pdf_device, bg = "transparent")
  ggsave(png_path, p, width = width, height = height, dpi = 300, bg = "transparent")
  if (has_svg) {
    svg_path <- file.path(fig_dir, paste0(name, ".svg"))
    ggsave(svg_path, p, width = width, height = height, device = svglite::svglite, bg = "transparent")
  }
}

# ---- Fig 1: yelp_penetration distribution ----------------------------------
p1 <- ggplot(county_month, aes(x = yelp_penetration)) +
  geom_histogram(bins = 60, fill = color_blue, color = "white", linewidth = 0.1) +
  labs(
    title = "Yelp penetration is continuous and heavily right-skewed",
    subtitle = "County-months, average new reviews per restaurant per month",
    x = "Yelp penetration", y = "County-months",
    caption = "Source: Data/regdata0626_variety.csv. Descriptive; not a model fit."
  ) +
  theme_custom()
save_fig(p1, "fig01_yelp_penetration_hist")

# ---- Fig 2: V_ct and HHI_ct distributions (two panels, no dual axis) -------
p2a <- ggplot(county_month, aes(x = V_ct)) +
  geom_histogram(binwidth = 1, fill = color_blue, color = "white", linewidth = 0.1) +
  labs(title = "Cuisine variety count (V_ct)", x = "V_ct", y = "County-months") +
  theme_custom()
save_fig(p2a, "fig02a_Vct_hist")

p2b <- ggplot(county_month, aes(x = HHI_ct)) +
  geom_histogram(bins = 50, fill = color_blue, color = "white", linewidth = 0.1) +
  labs(title = "Cuisine concentration (HHI_ct)", x = "HHI_ct", y = "County-months") +
  theme_custom()
save_fig(p2b, "fig02b_HHIct_hist")

# ---- Fig 3: time trends (separate charts, not dual-axis) -------------------
trend_penet <- county_month |>
  group_by(ym_date) |>
  summarise(mean_penetration = mean(yelp_penetration, na.rm = TRUE), .groups = "drop")

p3a <- ggplot(trend_penet, aes(x = ym_date, y = mean_penetration)) +
  geom_line(color = color_blue, linewidth = 0.8) +
  labs(
    title = "Mean Yelp penetration over time",
    x = NULL, y = "Mean yelp_penetration (county average)"
  ) +
  theme_custom()
save_fig(p3a, "fig03a_penetration_trend")

trend_Vct <- county_month |>
  group_by(ym_date) |>
  summarise(mean_Vct = mean(V_ct, na.rm = TRUE), .groups = "drop")

p3b <- ggplot(trend_Vct, aes(x = ym_date, y = mean_Vct)) +
  geom_line(color = color_blue_dark, linewidth = 0.8) +
  labs(
    title = "Mean cuisine variety (V_ct) over time",
    x = NULL, y = "Mean V_ct (county average)"
  ) +
  theme_custom()
save_fig(p3b, "fig03b_Vct_trend")

# ---- Fig 4: V_ct vs yelp_penetration — DESCRIPTIVE ONLY, not causal --------
# Binned means + a loess smooth for visual pattern only. This is NOT a test
# of the theory model's Proposition 1 (single-peaked V_ct / U-shaped HHI_ct
# in yelp_penetration) — that requires the reduced-form regression this pass
# explicitly excludes (see quality_reports/plans/). Labeled as such in the
# caption so it cannot be mistaken for a causal estimate downstream.
n_bins <- 30L
binned <- county_month |>
  mutate(penet_bin = ntile(yelp_penetration, n_bins)) |>
  group_by(penet_bin) |>
  summarise(
    mean_penetration = mean(yelp_penetration, na.rm = TRUE),
    mean_Vct = mean(V_ct, na.rm = TRUE),
    n = n(),
    .groups = "drop"
  )
# Equal-N binning (ntile) means every bin's `n` is ~nrow/n_bins by
# construction (~1216 here) — a size aesthetic on that is uninformative
# clutter, not a real signal. Fixed marker size instead.

# Restrict the loess smooth to the well-populated range (penetration <= p99)
# — the extreme right tail has too few county-months for a reliable local
# fit; extrapolating the smooth there is presentation noise, not signal.
penet_p99 <- quantile(county_month$yelp_penetration, 0.99, na.rm = TRUE)
smooth_data <- county_month |> filter(yelp_penetration <= penet_p99)

p4 <- ggplot() +
  geom_point(data = binned, aes(x = mean_penetration, y = mean_Vct),
             color = color_blue, alpha = 0.8, size = 3) +
  geom_smooth(data = smooth_data, aes(x = yelp_penetration, y = V_ct),
              method = "loess", formula = y ~ x, color = color_ink, linewidth = 0.6,
              fill = color_gridline, se = TRUE) +
  labs(
    title = "V_ct vs. Yelp penetration (raw pattern, not a causal estimate)",
    subtitle = paste0("Binned means (", n_bins, " equal-N bins, ~", round(nrow(county_month) / n_bins),
                       " obs/bin) + loess smooth (99th-pctile penetration and below)"),
    x = "Yelp penetration", y = "Mean V_ct",
    caption = paste0(
      "Descriptive only — no controls, no fixed effects, no causal ID.\n",
      "Visual grounding for the theory model's prediction, not a test of it."
    )
  ) +
  theme_custom() +
  theme(plot.caption = element_text(hjust = 0, lineheight = 1.1))
save_fig(p4, "fig04_Vct_vs_penetration_descriptive", width = 7, height = 4.8)

message("05_figures.R: wrote ", length(list.files(fig_dir)), " files to ", fig_dir)
