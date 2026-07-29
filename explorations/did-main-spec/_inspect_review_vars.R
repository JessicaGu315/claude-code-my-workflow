dt <- data.table::fread(here::here("Data", "regdata0626_variety.csv"),
                          select = c("entry_month_uidlocation", "cum_num_review",
                                     "yelp_review_count_overall", "yelp_num_review", "ym"),
                          showProgress = FALSE)
cat("entry_month_uidlocation sample:\n"); print(head(unique(dt$entry_month_uidlocation), 10))
cat("class:", class(dt$entry_month_uidlocation), "\n")
cat("NA share entry_month_uidlocation:", mean(is.na(dt$entry_month_uidlocation)), "\n")
cat("NA share cum_num_review:", mean(is.na(dt$cum_num_review)), "\n")
cat("summary cum_num_review:\n"); print(summary(dt$cum_num_review))
cat("summary yelp_review_count_overall:\n"); print(summary(dt$yelp_review_count_overall))
cat("summary yelp_num_review:\n"); print(summary(dt$yelp_num_review))
cat("ym sample:\n"); print(head(unique(dt$ym), 5))
