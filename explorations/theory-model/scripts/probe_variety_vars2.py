"""Follow-up probe: test CBSA2020 x ym (instead of market x ym) as the
granularity for n_restaurants/V_ct/HHI_ct, and check whether V_ct equals
the count of distinct cuisine_final types directly.
"""
import pandas as pd
import numpy as np

path = r"C:\Users\25131\product-variety\Data\regdata0626_variety.csv"
cols = ["market", "ym", "uid_clean", "CBSA2020", "cuisine_final", "cuisine_confidence",
        "low_confidence", "n_restaurants", "V_ct", "HHI_ct"]

df = pd.read_csv(path, usecols=cols, low_memory=False)
out = []

for geo in ["CBSA2020"]:
    out.append(f"===== Grouping by ({geo}, ym) =====")
    g = df.groupby([geo, "ym"], dropna=False)
    n_uniq_n_rest = g["n_restaurants"].nunique(dropna=True)
    n_uniq_V = g["V_ct"].nunique(dropna=True)
    n_uniq_HHI = g["HHI_ct"].nunique(dropna=True)
    out.append(f"  n_restaurants constant within cell: {(n_uniq_n_rest <= 1).mean():.2%}")
    out.append(f"  V_ct constant within cell:          {(n_uniq_V <= 1).mean():.2%}")
    out.append(f"  HHI_ct constant within cell:         {(n_uniq_HHI <= 1).mean():.2%}")

    cell = g.agg(
        n_rows=("uid_clean", "count"),
        n_restaurants_reported=("n_restaurants", "first"),
        V_ct_reported=("V_ct", "first"),
        HHI_ct_reported=("HHI_ct", "first"),
    ).reset_index()

    def cuisine_stats_all(sub):
        counts_all = sub["cuisine_final"].value_counts(dropna=True)
        counts_hc = sub.loc[sub["low_confidence"] == False, "cuisine_final"].value_counts(dropna=True)
        def hhi(counts):
            if counts.sum() == 0:
                return np.nan
            s = counts / counts.sum()
            return (s ** 2).sum()
        return pd.Series({
            "n_types_all": counts_all.shape[0],
            "hhi_all": hhi(counts_all),
            "n_types_highconf": counts_hc.shape[0],
            "hhi_highconf": hhi(counts_hc),
        })

    cstats = df.groupby([geo, "ym"], dropna=False).apply(cuisine_stats_all, include_groups=False).reset_index()
    merged = cell.merge(cstats, on=[geo, "ym"], how="left")

    out.append(f"  Total cells: {len(merged)}")
    match_n = (merged["n_rows"] == merged["n_restaurants_reported"]).mean()
    out.append(f"  n_rows == n_restaurants_reported: {match_n:.2%}")
    match_V_all = (merged["V_ct_reported"] == merged["n_types_all"]).mean()
    match_V_hc = (merged["V_ct_reported"] == merged["n_types_highconf"]).mean()
    out.append(f"  V_ct_reported == n_types_all (all cuisine rows): {match_V_all:.2%}")
    out.append(f"  V_ct_reported == n_types_highconf (low_confidence==False only): {match_V_hc:.2%}")

    corr_cols = ["n_rows", "n_restaurants_reported", "V_ct_reported", "HHI_ct_reported",
                 "n_types_all", "hhi_all", "n_types_highconf", "hhi_highconf"]
    out.append("  Correlations:")
    out.append(merged[corr_cols].corr().round(3).to_string())
    out.append("")
    out.append("  Sample 10 rows (largest n_restaurants_reported):")
    out.append(merged.sort_values("n_restaurants_reported", ascending=False).head(10).to_string())
    out.append("")

# Check low_confidence flag distribution
out.append("===== low_confidence / cuisine_confidence overview =====")
out.append(df["low_confidence"].value_counts(dropna=False).to_string())
out.append(df["cuisine_confidence"].describe().round(3).to_string())

with open(r"C:\Users\25131\product-variety\explorations\theory-model\probe_output2.txt", "w", encoding="utf-8") as f:
    f.write("\n".join(out))

print("done")
