suppressPackageStartupMessages({ library(data.table); library(dplyr) })

cols <- c("uid_clean", "uid_location", "ym", "cum_num_review")
raw <- fread(here::here("Data", "regdata0626_variety.csv"), select = cols, showProgress = FALSE, data.table = FALSE)

by_loc <- raw |> group_by(uid_location) |> summarise(n_distinct_uid_clean = n_distinct(uid_clean), .groups = "drop")
cat("uid_location count:", nrow(by_loc), "\n")
cat("uid_location with >1 distinct uid_clean (sequential/concurrent businesses):", sum(by_loc$n_distinct_uid_clean > 1), "\n")
print(table(by_loc$n_distinct_uid_clean))

cat("\n-- Do multiple uid_clean at the same uid_location+ym ever co-occur (concurrent rows)? --\n")
concurrent <- raw |> group_by(uid_location, ym) |> summarise(n_uid_clean_active = n_distinct(uid_clean), .groups = "drop")
cat("uid_location-ym cells with >1 concurrent uid_clean:", sum(concurrent$n_uid_clean_active > 1), "of", nrow(concurrent), "\n")

cat("\n-- Example uid_location with multiple uid_clean over time --\n")
multi_loc <- by_loc |> filter(n_distinct_uid_clean > 1) |> pull(uid_location) |> head(1)
print(raw |> filter(uid_location == multi_loc) |> arrange(ym) |> select(uid_location, uid_clean, ym, cum_num_review) |> head(20))
