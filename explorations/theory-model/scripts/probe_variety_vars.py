"""One-off data probe: infer how V_ct and HHI_ct are constructed in
Data/regdata0626_variety.csv, relative to n_restaurants and cuisine_final.
Not part of the production pipeline -- exploratory only (exploration-folder-protocol.md).
"""
import pandas as pd
import numpy as np

path = r"C:\Users\25131\product-variety\Data\regdata0626_variety.csv"
cols = ["market", "ym", "uid_clean", "cuisine_final", "cuisine_confidence",
        "low_confidence", "n_restaurants", "V_ct", "HHI_ct"]

df = pd.read_csv(path, usecols=cols, low_memory=False)

out = []
out.append(f"Total rows: {len(df)}")
out.append(f"Distinct market values: {df['market'].nunique()}  (sample: {df['market'].dropna().unique()[:10].tolist()})")
out.append(f"Distinct ym values: {df['ym'].nunique()}  (min={df['ym'].min()}, max={df['ym'].max()})")
out.append(f"Missingness: market={df['market'].isna().mean():.3%} ym={df['ym'].isna().mean():.3%} "
            f"n_restaurants={df['n_restaurants'].isna().mean():.3%} V_ct={df['V_ct'].isna().mean():.3%} "
            f"HHI_ct={df['HHI_ct'].isna().mean():.3%} cuisine_final={df['cuisine_final'].isna().mean():.3%}")

# Is (n_restaurants, V_ct, HHI_ct) constant within a (market, ym) cell?
g = df.groupby(["market", "ym"], dropna=False)
n_uniq_n_rest = g["n_restaurants"].nunique(dropna=True)
n_uniq_V = g["V_ct"].nunique(dropna=True)
n_uniq_HHI = g["HHI_ct"].nunique(dropna=True)
out.append("")
out.append("Within a (market, ym) cell, is the variable constant across restaurant-rows?")
out.append(f"  n_restaurants: {(n_uniq_n_rest <= 1).mean():.2%} of cells have <=1 distinct value")
out.append(f"  V_ct:          {(n_uniq_V <= 1).mean():.2%} of cells have <=1 distinct value")
out.append(f"  HHI_ct:        {(n_uniq_HHI <= 1).mean():.2%} of cells have <=1 distinct value")

# Build the actual per-cell stats from the row data
cell = g.agg(
    n_rows=("uid_clean", "count"),
    n_restaurants_reported=("n_restaurants", "first"),
    V_ct_reported=("V_ct", "first"),
    HHI_ct_reported=("HHI_ct", "first"),
).reset_index()

# distinct cuisine count and Herfindahl computed directly from cuisine_final shares
def cuisine_stats(sub):
    counts = sub["cuisine_final"].value_counts(dropna=True)
    n_types = counts.shape[0]
    if counts.sum() == 0:
        return pd.Series({"n_cuisine_types_actual": np.nan, "hhi_actual": np.nan, "n_rows_with_cuisine": 0})
    shares = counts / counts.sum()
    hhi = (shares ** 2).sum()
    return pd.Series({"n_cuisine_types_actual": n_types, "hhi_actual": hhi, "n_rows_with_cuisine": counts.sum()})

cstats = df.groupby(["market", "ym"], dropna=False).apply(cuisine_stats, include_groups=False).reset_index()
merged = cell.merge(cstats, on=["market", "ym"], how="left")

out.append("")
out.append(f"Total (market,ym) cells: {len(merged)}")
out.append("")
out.append("--- Correlations (pairwise, dropping NaN) ---")
corr_cols = ["n_rows", "n_restaurants_reported", "V_ct_reported", "HHI_ct_reported",
             "n_cuisine_types_actual", "hhi_actual"]
corr = merged[corr_cols].corr()
out.append(corr.round(3).to_string())

out.append("")
out.append("--- merged.describe() ---")
out.append(merged[corr_cols].describe().round(3).to_string())

out.append("")
out.append("--- Sample of 15 cells (sorted by n_restaurants_reported desc) ---")
sample = merged.sort_values("n_restaurants_reported", ascending=False).head(15)
out.append(sample.to_string())

out.append("")
out.append("--- Does n_rows == n_restaurants_reported? ---")
match = (merged["n_rows"] == merged["n_restaurants_reported"]).mean()
out.append(f"Exact match share: {match:.2%}")
out.append("Diff stats (n_rows - n_restaurants_reported):")
diff = merged["n_rows"] - merged["n_restaurants_reported"]
out.append(diff.describe().round(3).to_string())

with open(r"C:\Users\25131\product-variety\explorations\theory-model\probe_output.txt", "w", encoding="utf-8") as f:
    f.write("\n".join(out))

print("done, wrote probe_output.txt")
