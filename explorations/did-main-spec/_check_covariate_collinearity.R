suppressPackageStartupMessages({ library(data.table); library(dplyr) })

data_path <- here::here("Data", "regdata0626_variety.csv")
cols <- c("COUNTY_GEOID_2020", "ym", "income_avg_new", "pop_total_new",
          "pop_white_new", "pop_black_new", "pop_native_new", "pop_asian_new",
          "pop_other_new", "pop_hisp_new", "pop_under15_new", "pop_15to34_new",
          "pop_35to65_new", "pop_over65_new")
raw <- fread(data_path, select = cols, showProgress = FALSE, data.table = FALSE)
raw <- raw[sample(seq_len(nrow(raw)), 5000), ]  # quick check, no need for full 1.6M rows

race_sum <- with(raw, pop_white_new + pop_black_new + pop_native_new + pop_asian_new + pop_other_new)
age_sum  <- with(raw, pop_under15_new + pop_15to34_new + pop_35to65_new + pop_over65_new)

cat("Correlation(pop_total_new, race-group sum):", cor(raw$pop_total_new, race_sum, use = "complete.obs"), "\n")
cat("Correlation(pop_total_new, age-group sum):", cor(raw$pop_total_new, age_sum, use = "complete.obs"), "\n")
cat("Max |race_sum - pop_total_new|:", max(abs(race_sum - raw$pop_total_new), na.rm = TRUE), "\n")
cat("Max |age_sum - pop_total_new|:", max(abs(age_sum - raw$pop_total_new), na.rm = TRUE), "\n")

cat("\n-- rank check via QR on the 12 covariates + intercept --\n")
X <- as.matrix(cbind(1, raw[, c("income_avg_new","pop_total_new","pop_white_new","pop_black_new",
                                 "pop_native_new","pop_asian_new","pop_other_new","pop_hisp_new",
                                 "pop_under15_new","pop_15to34_new","pop_35to65_new","pop_over65_new")]))
cat("Matrix rank:", qr(X)$rank, "of", ncol(X), "columns\n")
cat("\nSummary of pop_hisp_new (often overlaps with race categories, not additive):\n")
print(summary(raw$pop_hisp_new))
