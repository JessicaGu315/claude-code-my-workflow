suppressPackageStartupMessages({ library(data.table); library(dplyr) })

cols <- c("uid_clean", "uid_location", "ym", "entry_month_uidlocation",
          "entry_time_overlap", "respond_begin")
raw <- fread(here::here("Data", "regdata0626_variety.csv"), select = cols, showProgress = FALSE, data.table = FALSE)

raw$ym_date <- as.Date(paste0(raw$ym, "-01"), format = "%Y-%m-%d")
raw$t_num <- year(raw$ym_date) * 12 + month(raw$ym_date)
ed <- as.Date(paste0(raw$entry_month_uidlocation, "-01"), format = "%Y-%m-%d")
raw$entry_t_num <- year(ed) * 12 + month(ed)
raw$tenure_months <- raw$t_num - raw$entry_t_num

cat("Total rows:", nrow(raw), "\n")
cat("NA tenure_months:", sum(is.na(raw$tenure_months)), "\n")
cat("Negative tenure rows:", sum(raw$tenure_months < 0, na.rm = TRUE),
    sprintf(" (%.2f%% of non-NA)\n", 100 * mean(raw$tenure_months < 0, na.rm = TRUE)))

cat("\n-- Is negative tenure concentrated at each uid_clean's FIRST observed row? --\n")
first_rows <- raw |> group_by(uid_clean) |> slice_min(ym_date, n = 1, with_ties = FALSE) |> ungroup()
cat("Of", nrow(first_rows), "restaurants' first observed row, negative tenure at first row:",
    sum(first_rows$tenure_months < 0, na.rm = TRUE), "\n")
cat("Negative tenure at a NON-first row (i.e. mid-panel):",
    sum(raw$tenure_months < 0, na.rm = TRUE) - sum(first_rows$tenure_months < 0, na.rm = TRUE), "\n")

cat("\n-- entry_time_overlap: what is it, does it relate? --\n")
print(table(raw$entry_time_overlap, useNA = "ifany")[1:10])
cat("\nCross-tab: entry_time_overlap x (tenure < 0)\n")
print(table(raw$entry_time_overlap, raw$tenure_months < 0, useNA = "ifany"))

cat("\n-- respond_begin vs entry_month_uidlocation for the negative-tenure example row set --\n")
bad <- raw |> filter(tenure_months < -10) |> select(uid_clean, ym, entry_month_uidlocation, respond_begin, entry_time_overlap, tenure_months) |> head(10)
print(bad)
