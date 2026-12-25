"""Render preview images from results/metrics.json."""
import json, os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "previews"); os.makedirs(OUT, exist_ok=True)
M = json.load(open(os.path.join(ROOT, "results", "metrics.json")))
INK, MUTED, GRID = "#1f2a37", "#6b7280", "#e5e7eb"
BLUE, TEAL, AMBER, RED, GREY = "#1f4e79", "#2a9d8f", "#e9a23b", "#c0392b", "#8d99ae"
plt.rcParams.update({"font.size": 10, "axes.edgecolor": GRID, "text.color": INK, "xtick.color": MUTED,
                     "ytick.color": MUTED, "axes.spines.top": False, "axes.spines.right": False,
                     "figure.facecolor": "white", "axes.grid": True, "grid.color": GRID, "grid.linewidth": 0.8})
SRC = "Source: the generated subscriber base (public, 24,000 subscribers, 21 fields), downloaded 24 Dec 2026"


def finish(fig, name, note=SRC):
    fig.text(0.01, 0.005, note, fontsize=7.5, color=MUTED)
    fig.tight_layout(rect=(0, 0.03, 1, 1))
    fig.savefig(os.path.join(OUT, name), dpi=150); plt.close(fig); print("wrote", name)


d = M["by_dimension"]
base = M["overall"][0]["churn_rate_pct"]
def rows(dim):
    return [r for r in d if r["dimension"] == dim]

# 1. contract
c = sorted(rows("Contract"), key=lambda r: -r["churn_rate_pct"])
fig, ax = plt.subplots(figsize=(9, 4.8))
ax.bar([r["member"] for r in c], [r["churn_rate_pct"] for r in c], color=[RED, AMBER, TEAL], width=0.5)
ax.axhline(base, color=INK, ls="--", lw=1)
ax.annotate(f"base rate {base:.1f}%", (2.35, base), xytext=(0, 4), textcoords="offset points", ha="right", fontsize=8.5)
for i, r in enumerate(c):
    ax.annotate(f"{r['churn_rate_pct']:.1f}%\n{r['customers']:,} customers", (i, r["churn_rate_pct"]),
                xytext=(0, 5), textcoords="offset points", ha="center", fontsize=9)
ax.set_ylabel("Churn rate (%)"); ax.set_ylim(0, 55)
ax.set_title("Contract length is the biggest single churn lever: 42.7% vs 2.8%", loc="left",
             fontsize=12.5, fontweight="bold")
finish(fig, "fig1_churn_by_contract.png")

# 2. tenure bands in order
order = ["0-6 months", "7-12 months", "13-24 months", "25-48 months", "49+ months"]
t = sorted(rows("Tenure band"), key=lambda r: order.index(r["member"]))
fig, ax = plt.subplots(figsize=(9.5, 4.8))
ax.bar([r["member"] for r in t], [r["churn_rate_pct"] for r in t], color=BLUE, width=0.55)
for i, r in enumerate(t):
    ax.annotate(f"{r['churn_rate_pct']:.1f}%\n{r['customers']:,}", (i, r["churn_rate_pct"]),
                xytext=(0, 5), textcoords="offset points", ha="center", fontsize=9)
ax.set_ylabel("Churn rate (%)"); ax.set_ylim(0, 62)
ax.set_title("Half of new subscribers are gone inside six months", loc="left", fontsize=12.5, fontweight="bold")
finish(fig, "fig2_churn_by_tenure.png")

# 3. contract x internet heatmap
lift = M["lift"]
contracts = ["Month-to-month", "One year", "Two year"]
internets = ["Fiber optic", "DSL", "No"]
grid = np.zeros((len(internets), len(contracts))); counts = np.zeros_like(grid)
for r in lift:
    grid[internets.index(r["internet"]), contracts.index(r["contract"])] = r["churn_rate_pct"]
    counts[internets.index(r["internet"]), contracts.index(r["contract"])] = r["customers"]
fig, ax = plt.subplots(figsize=(8.6, 4.6))
im = ax.imshow(grid, cmap="Reds", vmin=0, vmax=60, aspect="auto")
ax.set_xticks(range(len(contracts))); ax.set_xticklabels(contracts)
ax.set_yticks(range(len(internets))); ax.set_yticklabels(internets)
for i in range(len(internets)):
    for j in range(len(contracts)):
        ax.annotate(f"{grid[i, j]:.1f}%\n{int(counts[i, j]):,}", (j, i), ha="center", va="center",
                    color="white" if grid[i, j] > 32 else INK, fontsize=9.5)
ax.grid(False)
ax.set_title("Month-to-month on fiber churns at 54.6%, 2.1x the base rate", loc="left",
             fontsize=12.5, fontweight="bold")
finish(fig, "fig3_contract_internet_heatmap.png")

# 4. save-offer sizing
so = M["save_offer"][0]
fig, ax = plt.subplots(figsize=(9.5, 4.8))
labels = ["Target segment\nmonthly revenue", "Revenue from\nchurned customers", "Protected at a\n20% save rate"]
vals = [so["monthly_revenue"], so["monthly_revenue_churned"], so["monthly_revenue_protected_at_20pct"]]
ax.bar(labels, vals, color=[BLUE, RED, TEAL], width=0.5)
for i, v in enumerate(vals):
    ax.annotate(f"${v:,.0f}", (i, v), xytext=(0, 5), textcoords="offset points", ha="center", fontsize=9.5)
ax.set_ylabel("Monthly revenue (USD)")
ax.set_title(f"Save-offer sizing: {so['target_customers']:,} customers, {so['churn_rate_pct']:.1f}% churn, "
             f"${so['annual_revenue_protected_at_20pct']:,.0f} a year protected", loc="left",
             fontsize=12, fontweight="bold")
finish(fig, "fig4_save_offer_sizing.png")
