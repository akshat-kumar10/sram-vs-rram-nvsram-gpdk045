import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import os

plt.rcParams.update({
    "font.family": "DejaVu Sans",
    "font.size": 9,
    "axes.titlesize": 10.5,
    "axes.titleweight": "bold",
    "axes.labelsize": 9.5,
    "grid.alpha": 0.3,
    "axes.grid": True,
})

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PLOT = os.path.join(ROOT, "results", "plots")
os.makedirs(PLOT, exist_ok=True)

fig, axes = plt.subplots(1, 3, figsize=(13.6, 4.35))

# (a) Layout Cell Area (verified gpdk045 DRC=0, LVS-clean bBox)
names_a = ["6T SRAM\n(6 MOS)", "1T1R RRAM\n(1.2u/45n + BEOL)"]
vals_a = [15.781, 2.899]
bars = axes[0].bar(names_a, vals_a, color=["#1f77b4", "#e6550d"], edgecolor="#333", width=0.55)
for b, v in zip(bars, vals_a):
    axes[0].text(b.get_x() + b.get_width()/2, v + 0.4, f"{v:.2f} µm²", ha="center", fontweight="bold", fontsize=8.8)
axes[0].text(1, 2.899 + 2.4, "5.44× smaller\n(−81.6% area)", ha="center", fontsize=8.0, color="#a63603", fontweight="bold",
             bbox=dict(boxstyle="round,pad=0.25", facecolor="#fff4ec", edgecolor="#e6550d"))
axes[0].set_ylabel("Measured Layout Area (µm²)")
axes[0].set_title("(a) Cell Area (gpdk045, 0 DRC / LVS Clean)")
axes[0].set_ylim(0, 19.5)

# (b) Write / SET Energy (log scale: fJ vs pJ!)
names_e = ["6T SRAM\nWrite '1'", "6T2M\nStore", "1T1R\nVTEAM SET", "1T1R\nSTF SET", "1T1R\nCUST SET"]
vals_e = [1.84, 76.0, 4977.0, 5822.0, 5145.0]  # in fJ
cols_e = ["#1f77b4", "#9467bd", "#2ca02c", "#d62728", "#e6550d"]
bars = axes[1].bar(range(len(names_e)), vals_e, color=cols_e, edgecolor="#333", width=0.62)
axes[1].set_yscale("log")
axes[1].set_xticks(range(len(names_e)))
axes[1].set_xticklabels(names_e, fontsize=7.3)
axes[1].set_ylabel("Energy (fJ, log scale)")
axes[1].set_title("(b) Write / Store / SET Energy (Log Scale)")
axes[1].set_ylim(0.5, 25000)
lbl_e = ["1.84 fJ", "76 fJ", "4.98 pJ", "5.82 pJ", "5.15 pJ"]
for b, v, lb in zip(bars, vals_e, lbl_e):
    axes[1].text(b.get_x() + b.get_width()/2, v * 1.25, lb, ha="center", fontsize=7.2, fontweight="bold")

# (c) Write / SET Delay (log scale: ps vs ns!)
names_t = ["6T SRAM\nWrite '1'", "6T SRAM\nRead (100mV)", "1T1R\nSTF SET", "1T1R\nCUST SET", "1T1R\nVTEAM SET"]
vals_t = [34.4, 17.4, 430.0, 1950.0, 2090.0]  # in ps
cols_t = ["#1f77b4", "#6baed6", "#d62728", "#e6550d", "#2ca02c"]
bars = axes[2].bar(range(len(names_t)), vals_t, color=cols_t, edgecolor="#333", width=0.62)
axes[2].set_yscale("log")
axes[2].set_xticks(range(len(names_t)))
axes[2].set_xticklabels(names_t, fontsize=7.3)
axes[2].set_ylabel("Delay (ps, log scale)")
axes[2].set_title("(c) Access / Switching Speed (Log Scale)")
axes[2].set_ylim(5, 10000)
lbl_t = ["34.4 ps", "17.4 ps", "0.43 ns", "1.95 ns", "2.09 ns"]
for b, v, lb in zip(bars, vals_t, lbl_t):
    axes[2].text(b.get_x() + b.get_width()/2, v * 1.25, lb, ha="center", fontsize=7.2, fontweight="bold")

fig.suptitle("6T SRAM vs. 1T1R RRAM vs. 6T2M NV-SRAM Trade-Off Summary (gpdk045, Spectre 15.1.0)", fontweight="bold", y=0.99)
fig.tight_layout(rect=[0, 0, 1, 0.94])
outp = os.path.join(PLOT, "fig6_area_energy_delay_summary.png")
fig.savefig(outp, dpi=220)
plt.close(fig)
print("SAVED:", outp)
