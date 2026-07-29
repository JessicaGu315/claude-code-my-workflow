suppressPackageStartupMessages({ library(data.table); library(dplyr) })

cols <- c("uid_clean", "uid_location", "ym", "entry_month_uidlocation", "entry_month",
          "COUNTY_GEOID_2020")
raw <- fread(here::here("Data", "regdata0626_variety.csv"), select = cols, showProgress = FALSE, data.table = FALSE)

raw$ym_date <- as.Date(paste0(raw$ym, "-01"), format = "%Y-%m-%d")
raw$t_num <- year(raw$ym_date) * 12 + month(raw$ym_date)
ed <- as.Date(paste0(raw$entry_month_uidlocation, "-01"), format = "%Y-%m-%d")
raw$entry_t_num <- year(ed) * 12 + month(ed)
raw$tenure_months <- raw$t_num - raw$entry_t_num

cat("Total rows:", nrow(raw), "\n")
cat("Rows with negative tenure:", sum(raw$tenure_months < 0), sprintf(" (%.2f%%)\n", 100*mean(raw$tenure_months < 0)))
cat("Rows with tenure == 0:", sum(raw$tenure_months == 0), "\n")

cat("\n-- Does entry_month_uidlocation vary within the same uid_location? --\n")
varies <- raw |> group_by(uid_location) |> summarise(n_distinct_entry = n_distinct(entry_month_uidlocation), .groups="drop")
cat("uid_location groups with >1 distinct entry_month_uidlocation value:", sum(varies$n_distinct_entry > 1), "of", nrow(varies), "\n")

cat("\n-- Does entry_month_uidlocation vary within the same uid_clean? --\n")
varies2 <- raw |> group_by(uid_clean) |> summarise(n_distinct_entry = n_distinct(entry_month_uidlocation), n_distinct_loc = n_distinct(uid_location), .groups="drop")
cat("uid_clean groups with >1 distinct entry_month_uidlocation value:", sum(varies2$n_distinct_entry > 1), "of", nrow(varies2), "\n")
cat("uid_clean groups with >1 distinct uid_location value:", sum(varies2$n_distinct_loc > 1), "of", nrow(varies2), "\n")

cat("\n-- Example: a uid_clean with negative tenure somewhere --\n")
bad_uid <- raw |> filter(tenure_months < 0) |> pull(uid_clean) |> head(1)
print(raw |> filter(uid_clean == bad_uid) |> arrange(ym_date) |>
        select(uid_clean, uid_location, ym, entry_month_uidlocation, entry_month, tenure_months) |>
        head(15))

cat("\n-- Distribution of tenure_months among negative cases --\n")
print(summary(raw$tenure_months[raw$tenure_months < 0]))

cat("\n-- entry_month vs entry_month_uidlocation: how often do they differ? --\n")
cat("Differ:", sum(raw$entry_month != raw$entry_month_uidlocation, na.rm=TRUE), "of", nrow(raw), "\n")
