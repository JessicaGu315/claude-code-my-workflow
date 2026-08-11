# =============================================================================
# 04_tables.R — Overall ATT summary table, archetype x outcome.
#
# Reads scripts/R/_outputs/all_results.rds (written by 03_analyze.R). Writes
# a passport-style summary table (.csv + .tex) mapping every reported number
# back to its generating .rds file.
# =============================================================================

suppressPackageStartupMessages(library(dplyr))

results_path <- file.path(OUT_DIR, "all_results.rds")
if (!file.exists(results_path)) {
  stop("04_tables.R: ", results_path, " missing. Run 00_run_all.R first.")
}
all_results <- readRDS(results_path)

extract_row <- function(res, kind) {
  if (is.null(res) || isFALSE(res$ok)) {
    return(data.frame(label = res$label, yname = res$yname, kind = kind,
                       overall_att = NA, overall_se = NA, overall_cil = NA, overall_ciu = NA,
                       pretrend_wald_p = NA, honest_mbar0_lb = NA, honest_mbar0_ub = NA,
                       honest_mbar1_lb = NA, honest_mbar1_ub = NA, note = "ESTIMATION FAILED"))
  }
  g <- res$agg_group
  # Defensive: coerce any zero-length field to NA_real_ before data.frame()
  # construction, rather than letting a silent upstream shape mismatch crash
  # table-building (as happened once with pretrend_wald_p -- see 03_analyze.R).
  scalar_or_na <- function(x) if (length(x) == 1) x else NA_real_
  row <- data.frame(
    label = res$label, yname = res$yname, kind = kind,
    overall_att = scalar_or_na(g$overall.att), overall_se = scalar_or_na(g$overall.se),
    overall_cil = scalar_or_na(g$overall.att) - 1.96 * scalar_or_na(g$overall.se),
    overall_ciu = scalar_or_na(g$overall.att) + 1.96 * scalar_or_na(g$overall.se),
    pretrend_wald_p = scalar_or_na(res$pretrend_wald_p),
    honest_mbar0_lb = NA, honest_mbar0_ub = NA, honest_mbar1_lb = NA, honest_mbar1_ub = NA,
    note = ""
  )
  if (!is.null(res$honest) && isTRUE(res$honest$ok)) {
    hr <- res$honest$result
    m0 <- hr[hr$Mbar == 0, ]; m1 <- hr[hr$Mbar == 1, ]
    if (nrow(m0)) { row$honest_mbar0_lb <- m0$lb[1]; row$honest_mbar0_ub <- m0$ub[1] }
    if (nrow(m1)) { row$honest_mbar1_lb <- m1$lb[1]; row$honest_mbar1_ub <- m1$ub[1] }
  } else if (!is.null(res$honest)) {
    row$note <- paste("HonestDiD skipped:", res$honest$reason)
  }
  row
}

full_rows  <- bind_rows(lapply(all_results$full_results, extract_row, kind = "full"))
light_rows <- bind_rows(lapply(all_results$light_results, extract_row, kind = "light"))
summary_table <- bind_rows(full_rows, light_rows) %>%
  arrange(yname, label) %>%
  mutate(across(where(is.numeric), ~ round(., 3)))

write.csv(summary_table, file.path(OUT_DIR, "att_summary_table.csv"), row.names = FALSE)

# ---- Minimal LaTeX table for paper inclusion --------------------------------
tex_rows <- sprintf(
  "%s & %s & %.2f & %.2f & [%.2f, %.2f] & %.3f \\\\",
  summary_table$label, summary_table$yname, summary_table$overall_att, summary_table$overall_se,
  summary_table$overall_cil, summary_table$overall_ciu, summary_table$pretrend_wald_p
)
tex <- c(
  "\\begin{tabular}{llrrlr}",
  "\\toprule",
  "Archetype & Outcome & ATT & SE & 95\\% CI & Pre-trend $p$ \\\\",
  "\\midrule",
  tex_rows,
  "\\bottomrule",
  "\\end{tabular}"
)
writeLines(tex, file.path(OUT_DIR, "att_summary_table.tex"))

message("04_tables.R: wrote att_summary_table.{csv,tex} -- ", nrow(summary_table), " rows")
print(summary_table)
