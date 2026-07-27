# =============================================================================
# 04_tables.R — Summary-statistics table (descriptive, this pass — no
# regression table yet; see quality_reports/plans/ for scope).
# =============================================================================

results_path <- file.path(OUT_DIR, "eda_results.rds")
if (!file.exists(results_path)) {
  stop("04_tables.R: ", results_path, " missing. Run 00_run_all.R first.")
}
results <- readRDS(results_path)

dir.create(file.path(OUT_DIR, "tables"), showWarnings = FALSE, recursive = TRUE)

# ---- Summary statistics table (LaTeX) --------------------------------------
d <- results$dist_summary
var_labels <- c(
  V_ct = "Variety count ($V_{ct}$)",
  HHI_ct = "Cuisine HHI ($HHI_{ct}$)",
  n_restaurants = "Restaurants per county-month",
  yelp_penetration = "Yelp penetration (reviews/restaurant/month)",
  share_downtown = "Share downtown",
  share_near_highway = "Share near highway",
  share_chain = "Share chain-affiliated"
)

tex_rows <- sprintf(
  "%s & %d & %.3f & %.3f & %.3f & %.3f & %.3f & %.3f \\\\",
  var_labels[d$variable], d$n, d$mean, d$sd, d$min, d$p25, d$p50, d$max
)

tex <- c(
  "\\begin{tabular}{lrrrrrrr}",
  "\\toprule",
  "Variable & $N$ & Mean & SD & Min & P25 & Median & Max \\\\",
  "\\midrule",
  tex_rows,
  "\\bottomrule",
  "\\end{tabular}"
)

tex_path <- file.path(OUT_DIR, "tables", "table_summary_stats.tex")
writeLines(tex, con = tex_path)
message("Wrote ", tex_path)

# ---- Same table as HTML for quick viewing -----------------------------
html_rows <- sprintf(
  "<tr><td>%s</td><td>%d</td><td>%.3f</td><td>%.3f</td><td>%.3f</td><td>%.3f</td><td>%.3f</td><td>%.3f</td></tr>",
  var_labels[d$variable], d$n, d$mean, d$sd, d$min, d$p25, d$p50, d$max
)
html <- c(
  "<table border='1' cellpadding='4' cellspacing='0'>",
  "<tr><th>Variable</th><th>N</th><th>Mean</th><th>SD</th><th>Min</th><th>P25</th><th>Median</th><th>Max</th></tr>",
  html_rows,
  "</table>"
)
html_path <- file.path(OUT_DIR, "tables", "table_summary_stats.html")
writeLines(html, con = html_path)
message("Wrote ", html_path)

# ---- Panel-balance / entry-exit / cuisine-switch facts (plain text) -------
facts_path <- file.path(OUT_DIR, "tables", "panel_facts.txt")
pb <- results$panel_balance
cs <- results$cuisine_switch_summary
facts <- c(
  sprintf("Counties: %d", pb$n_counties),
  sprintf("Months in sample: %d (%s to %s)", pb$n_months_in_sample,
          pb$date_range[1], pb$date_range[2]),
  sprintf("Share of counties observed in every sample month: %.1f%%",
          100 * pb$share_counties_fully_balanced),
  sprintf("Unique restaurants (uid_clean): %d", results$n_unique_restaurants),
  sprintf("Unique entry months: %d", results$n_unique_entry_months),
  sprintf("Unique exit months: %d", results$n_unique_exit_months),
  sprintf("Share of yelp_penetration observations > 1: %.1f%%",
          100 * results$share_penetration_above_1),
  "",
  "-- Cuisine-switching (descriptive only, high-confidence assignments) --",
  sprintf("Restaurants tabulated: %d", cs$n_restaurants_high_confidence),
  sprintf("Share that ever switch cuisine_final: %.2f%%",
          100 * cs$share_ever_switched),
  sprintf("Total switch events: %d", cs$n_switch_events_total),
  sprintf("Mean switch events among switchers: %.2f", cs$mean_switch_events_among_switchers)
)
writeLines(facts, con = facts_path)
message("Wrote ", facts_path)
