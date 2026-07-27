"""Follow-up probe #3: test COUNTY_GEOID_2020 x ym as the granularity for
V_ct/HHI_ct/n_restaurants (user correction: "ct" = county x time), and
characterize yelp_penetration's actual distribution/definition.
"""
import pandas as pd
import numpy as np

path = r"C:\Users\25131\product-variety\Data\regdata0626_variety.csv"
cols = ["COUNTY_GEOID_2020", "COUNTY_NAME_2020", "ym", "uid_clean", "cuisine_final",
        "low_confidence", "n_restaurants", "V_ct", "HHI_ct", "yelp_penetration",
        "yelp_penetration_mkt", "yelp_num_review"]

df = pd.read_csv(path, usecols=cols, low_memory=False)
out = []

geo = "COUNTY_GEOID_2020"
out.append(f"===== Grouping by ({geo}, ym) =====")
g = df.groupby([geo, "ym"], dropna=False)
n_uniq_n_rest = g["n_restaurants"].nunique(dropna=True)
n_uniq_V = g["V_ct"].nunique(dropna=True)
n_uniq_HHI = g["HHI_ct"].nunique(dropna=True)
n_uniq_penet = g["yelp_penetration"].nunique(dropna=True)
out.append(f"  n_restaurants constant within cell: {(n_uniq_n_rest <= 1).mean():.2%}")
out.append(f"  V_ct constant within cell:          {(n_uniq_V <= 1).mean():.2%}")
out.append(f"  HHI_ct constant within cell:         {(n_uniq_HHI <= 1).mean():.2%}")
out.append(f"  yelp_penetration constant within cell: {(n_uniq_penet <= 1).mean():.2%}")

cell = g.agg(
    n_rows=("uid_clean", "count"),
    n_restaurants_reported=("n_restaurants", "first"),
    V_ct_reported=("V_ct", "first"),
    HHI_ct_reported=("HHI_ct", "first"),
    yelp_pen_reported=("yelp_penetration", "first"),
    yelp_num_review_sum=("yelp_num_review", "sum"),
).reset_index()

def cuisine_stats_all(sub):
    counts_all = sub["cuisine_final"].value_counts(dropna=True)
    def hhi(counts):
        if counts.sum() == 0:
            return np.nan
        s = counts / counts.sum()
        return (s ** 2).sum()
    return pd.Series({"n_types_all": counts_all.shape[0], "hhi_all": hhi(counts_all)})

cstats = df.groupby([geo, "ym"], dropna=False).apply(cuisine_stats_all, include_groups=False).reset_index()
merged = cell.merge(cstats, on=[geo, "ym"], how="left")

out.append(f"  Total cells: {len(merged)}")
match_n = (merged["n_rows"] == merged["n_restaurants_reported"]).mean()
out.append(f"  n_rows == n_restaurants_reported: {match_n:.2%}")
match_V = (merged["V_ct_reported"] == merged["n_types_all"]).mean()
out.append(f"  V_ct_reported == n_types_all: {match_V:.2%}")

out.append("  Correlations:")
corr_cols = ["n_rows", "n_restaurants_reported", "V_ct_reported", "HHI_ct_reported", "n_types_all", "hhi_all"]
out.append(merged[corr_cols].corr().round(3).to_string())

# Check yelp_penetration = avg new reviews per restaurant per month within county
out.append("")
out.append("  --- yelp_penetration vs (sum of yelp_num_review in cell / n_restaurants_reported) ---")
merged["implied_penetration"] = merged["yelp_num_review_sum"] / merged["n_restaurants_reported"]
out.append(merged[["yelp_pen_reported", "implied_penetration"]].corr().round(3).to_string())
out.append(merged[["yelp_pen_reported", "implied_penetration"]].describe().round(3).to_string())
out.append("")
out.append("  Sample 10 rows:")
out.append(merged[[geo, "ym", "n_rows", "n_restaurants_reported", "V_ct_reported", "n_types_all",
                    "yelp_pen_reported", "implied_penetration"]].sample(10, random_state=1).to_string())

with open(r"C:\Users\25131\product-variety\explorations\theory-model\output\probe_output4_county.txt", "w", encoding="utf-8") as f:
    f.write("\n".join(out))

print("done")
