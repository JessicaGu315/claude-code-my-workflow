# =============================================================================
# 05_figures.R — Event-study plots (uniform + pointwise bands), HonestDiD
# sensitivity plots, and the TWFE cross-check comparison.
# =============================================================================

if (!exists("OUT_DIR", inherits = FALSE)) {
  stop("05_figures.R: OUT_DIR missing. Run 00_run_all.R (not this script directly).")
}
if (exists("PROJECT_SEED", inherits = FALSE)) set.seed(PROJECT_SEED)

suppressPackageStartupMessages(library(ggplot2))

results_path <- file.path(OUT_DIR, "all_results.rds")
if (!file.exists(results_path)) stop("05_figures.R: ", results_path, " missing. Run 00_run_all.R first.")
all_results <- readRDS(results_path)

# --- Palette (r-code-conventions.md sec 4) ------------------------------------
palette_categorical <- c("#2a78d6", "#eb6834", "#1baf7a")
ink_primary   <- "#0b0b0b"
ink_secondary <- "#52514e"
ink_muted     <- "#898781"
gridline      <- "#e1e0d9"

theme_custom <- function(base_size = 13) {
  theme_minimal(base_size = base_size) +
    theme(
      plot.title = element_text(face = "bold", color = ink_primary),
      plot.subtitle = element_text(color = ink_secondary),
      axis.text = element_text(color = ink_secondary),
      panel.grid = element_line(color = gridline),
      legend.position = "bottom"
    )
}

# ---- Event-study plot: uniform + pointwise bands (did-conventions.md HARD) --
event_study_df <- function(agg_dynamic) {
  data.frame(
    e = agg_dynamic$egt,
    att = agg_dynamic$att.egt,
    se = agg_dynamic$se.egt,
    crit_uniform = agg_dynamic$crit.val.egt
  )
}

plot_event_study <- function(res, title_suffix = "") {
  d <- event_study_df(res$agg_dynamic)
  d$pw_lo <- d$att - 1.96 * d$se
  d$pw_hi <- d$att + 1.96 * d$se
  d$un_lo <- d$att - d$crit_uniform * d$se
  d$un_hi <- d$att + d$crit_uniform * d$se

  ggplot(d, aes(x = e, y = att)) +
    geom_hline(yintercept = 0, color = ink_secondary, linewidth = 0.4) +
    geom_vline(xintercept = -0.5, color = gridline, linewidth = 0.4, linetype = "dashed") +
    geom_ribbon(aes(ymin = un_lo, ymax = un_hi), fill = palette_categorical[1], alpha = 0.12) +
    geom_ribbon(aes(ymin = pw_lo, ymax = pw_hi), fill = palette_categorical[1], alpha = 0.25) +
    geom_line(color = palette_categorical[1], linewidth = 0.8) +
    geom_point(color = palette_categorical[1], size = 1.8) +
    labs(
      title = paste0("Event study: ", res$label, " -- ", res$yname, title_suffix),
      subtitle = "Dark band = pointwise 95% CI; light band = uniform/simultaneous CI",
      x = "Months relative to AI-ban rule adoption", y = "ATT(e)"
    ) +
    theme_custom()
}

fig_dir <- file.path(OUT_DIR, "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

for (key in names(all_results$full_results)) {
  res <- all_results$full_results[[key]]
  if (!isTRUE(res$ok)) next
  p <- plot_event_study(res)
  ggsave(file.path(fig_dir, paste0("event_study_", key, ".png")), p, width = 10, height = 5, bg = "white")
}

# ---- Faceted overview: all archetypes, one plot per primary outcome --------
for (yname in c("unique_active_users", "n_posts")) {
  rows <- list()
  for (key in names(all_results$full_results)) {
    res <- all_results$full_results[[key]]
    if (!isTRUE(res$ok) || res$yname != yname || res$label == "pooled") next
    d <- event_study_df(res$agg_dynamic)
    d$archetype <- res$label
    rows[[key]] <- d
  }
  if (length(rows) == 0) next
  d_all <- do.call(rbind, rows)
  d_all$pw_lo <- d_all$att - 1.96 * d_all$se
  d_all$pw_hi <- d_all$att + 1.96 * d_all$se

  p <- ggplot(d_all, aes(x = e, y = att)) +
    geom_hline(yintercept = 0, color = ink_secondary, linewidth = 0.4) +
    geom_vline(xintercept = -0.5, color = gridline, linewidth = 0.4, linetype = "dashed") +
    geom_ribbon(aes(ymin = pw_lo, ymax = pw_hi), fill = palette_categorical[1], alpha = 0.2) +
    geom_line(color = palette_categorical[1], linewidth = 0.7) +
    geom_point(color = palette_categorical[1], size = 1.3) +
    facet_wrap(~ archetype, scales = "free_y") +
    labs(
      title = paste0("Event study by Community Archetype: ", yname),
      subtitle = "Pointwise 95% CI shown; see per-archetype figures for uniform bands",
      x = "Months relative to AI-ban rule adoption", y = "ATT(e)"
    ) +
    theme_custom()
  ggsave(file.path(fig_dir, paste0("event_study_by_archetype_", yname, ".png")), p,
         width = 12, height = 7, bg = "white")
}

# ---- HonestDiD sensitivity plots --------------------------------------------
for (key in names(all_results$full_results)) {
  res <- all_results$full_results[[key]]
  if (!isTRUE(res$ok) || is.null(res$honest) || !isTRUE(res$honest$ok)) next
  hr <- res$honest$result
  if (!all(c("Mbar", "lb", "ub") %in% names(hr))) next

  p <- ggplot(hr, aes(x = factor(Mbar), y = (lb + ub) / 2)) +
    geom_hline(yintercept = 0, color = ink_secondary, linewidth = 0.4) +
    geom_errorbar(aes(ymin = lb, ymax = ub), color = palette_categorical[2], width = 0.15, linewidth = 0.8) +
    geom_point(color = palette_categorical[2], size = 2.2) +
    labs(
      title = paste0("HonestDiD sensitivity (relative magnitudes): ", res$label, " -- ", res$yname),
      subtitle = "Robust confidence sets under increasing violations of parallel trends (Mbar)",
      x = expression(bar(M)), y = "Overall ATT (robust CI)"
    ) +
    theme_custom()
  ggsave(file.path(fig_dir, paste0("honestdid_", key, ".png")), p, width = 8, height = 5, bg = "white")
}

# ---- Cross-check: att_gt(reg) vs. the earlier TWFE benchmark ----------------
twfe_path <- file.path(OUT_DIR, "diagnostics", "twfe_event_study.rds")
if (file.exists(twfe_path) && !is.null(all_results$reg_crosscheck)) {
  twfe <- readRDS(twfe_path)
  for (yname in names(all_results$reg_crosscheck)) {
    if (!yname %in% names(twfe$fits)) next
    reg_d <- event_study_df(all_results$reg_crosscheck[[yname]]$agg_dynamic)
    reg_d$source <- "att_gt(reg), pooled, no covariates"

    twfe_coefs <- broom::tidy(twfe$fits[[yname]])
    twfe_coefs <- twfe_coefs[grepl("^rel_time_capped::", twfe_coefs$term), ]
    twfe_d <- data.frame(
      e = as.integer(sub("rel_time_capped::(-?\\d+):treat", "\\1", twfe_coefs$term)),
      att = twfe_coefs$estimate, source = "TWFE benchmark (unit+month FE)"
    )
    combined <- rbind(reg_d[, c("e", "att", "source")], twfe_d)

    p <- ggplot(combined, aes(x = e, y = att, color = source)) +
      geom_hline(yintercept = 0, color = ink_secondary, linewidth = 0.4) +
      geom_vline(xintercept = -0.5, color = gridline, linewidth = 0.4, linetype = "dashed") +
      geom_line(linewidth = 0.8) + geom_point(size = 1.8) +
      scale_color_manual(values = palette_categorical[1:2]) +
      labs(
        title = paste0("Cross-check: att_gt(reg) vs. TWFE benchmark -- ", yname),
        subtitle = "did-conventions.md HARD check: divergence should be attributable to design, not a bug",
        x = "Months relative to AI-ban rule adoption", y = "Coefficient / ATT(e)", color = NULL
      ) +
      theme_custom()
    ggsave(file.path(fig_dir, paste0("crosscheck_reg_vs_twfe_", yname, ".png")), p,
           width = 10, height = 5, bg = "white")
  }
} else {
  message("05_figures.R: skipping reg-vs-TWFE cross-check plot (missing twfe_event_study.rds or reg_crosscheck)")
}

message("05_figures.R: figures written to ", fig_dir)
