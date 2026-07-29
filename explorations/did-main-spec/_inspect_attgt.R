res <- readRDS(here::here("explorations", "did-main-spec", "diagnostic_hhi_comparison_group_check.rds"))
att_obj <- res$cs_notyettreated$att_gt
cat("Class:", class(att_obj), "\n")
cat("Names:", paste(names(att_obj), collapse = ", "), "\n")
str(att_obj[c("group", "t", "att", "se")], max.level = 1)
