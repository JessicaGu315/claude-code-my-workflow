res <- readRDS(here::here("explorations", "did-main-spec", "diagnostic_hhi_comparison_group_check.rds"))
agg <- res$cs_notyettreated$agg
cat("Class:", class(agg), "\n")
cat("Names:", paste(names(agg), collapse = ", "), "\n")
cat("\n-- group-level (type='group') fields --\n")
print(data.frame(egt = agg$egt, att.egt = agg$att.egt, se.egt = agg$se.egt))
