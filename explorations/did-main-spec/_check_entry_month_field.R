suppressPackageStartupMessages({ library(data.table); library(dplyr) })

cols <- c("uid_clean", "uid_location", "ym", "entry_month", "entry_month_uidlocation",
          "respond_begin", "entry_time_overlap")
raw <- fread(here::here("Data", "regdata0626_variety.csv"), select = cols, showProgress = FALSE, data.table = FALSE)

raw$ym_date <- as.Date(paste0(raw$ym, "-01"), format = "%Y-%m-%d")
raw$t_num <- year(raw$ym_date) * 12 + month(raw$ym_date)
em <- as.Date(paste0(raw$entry_month, "-01"), format = "%Y-%m-%d")
raw$entry_t_num_plain <- year(em) * 12 + month(em)
raw$tenure_plain <- raw$t_num - raw$entry_t_num_plain

cat("Negative tenure using plain entry_month:", sum(raw$tenure_plain < 0, na.rm = TRUE),
    sprintf(" (%.4f%%)\n", 100 * mean(raw$tenure_plain < 0, na.rm = TRUE)))
cat("NA entry_month:", sum(is.na(raw$entry_month) | raw$entry_month == ""), "\n")

cat("\n-- Same example restaurants, plain entry_month vs respond_begin --\n")
print(raw |> filter(uid_clean %in% c(93, 163)) |>
        group_by(uid_clean) |>
        slice_min(ym_date, n = 1) |>
        select(uid_clean, ym, entry_month, entry_month_uidlocation, respond_begin, entry_time_overlap))

cat("\n-- Does plain entry_month match respond_begin's month more closely? sample of 10 negative-uidlocation-tenure rows --\n")
print(raw |> filter(t_num - {ed <- as.Date(paste0(entry_month_uidlocation,"-01")); year(ed)*12+month(ed)} < 0) |>
        select(uid_clean, ym, entry_month, entry_month_uidlocation, respond_begin) |> head(10))
