# 6T SRAM vs. Memristor-Based RAM (1T1R RRAM & 6T2M NV-SRAM) in `gpdk045`

A Cadence Virtuoso IC617 + Spectre 15.1.0 benchmark comparing **conventional 6T CMOS SRAM**, **1T1R RRAM**, and **6T2M Non-Volatile SRAM (NV-SRAM)** in **`gpdk045_v_5_0`**, evaluating **three Verilog-A memristor models** on the exact same 1T1R selector and pulse protocol:

- **Model A (Published):** **VTEAM** (`scripts/va/memristor_vteam.va`, Kvatinsky et al., *IEEE TCAS-II* 2015)
- **Model B (Published):** **Stanford-PKU RRAM** (`scripts/va/memristor_stanford.va`, physics-based `HfO_x` filament-gap model with exponential `sinh(V/V_0)` tunneling, Joule heating, and optional `stoch_en` cycle-to-cycle variation toggle)
- **Model C (Custom):** **Custom Behavioral Threshold** (`scripts/va/memristor_custom.va`, piecewise-linear state-variable baseline)

---

## 1. Architecture Comparison (`gpdk045`, `27°C`, Spectre 15.1.0)

| Metric | Conventional 6T SRAM | 1T1R RRAM (VTEAM) | 1T1R RRAM (Stanford-PKU) | 1T1R RRAM (Custom PWL) | 6T2M NV-SRAM (Bonus) |
| --- | --- | --- | --- | --- | --- |
| **Volatility** | Volatile | **Non-Volatile** | **Non-Volatile** | **Non-Volatile** | **Non-Volatile** |
| **Write / SET Delay** | **`34.4 ps`** | `2.09 ns` | **`0.43 ns`** | `1.95 ns` | 6T-speed active / `7 ns` store |
| **RESET Delay** | n/a | `0.96 ns` | **`0.36 ns`** | `0.45 ns` | — |
| **Read Delay** | **`11.3 ps`** (`50 mV`) / **`17.4 ps`** (`100 mV`) | Current sense (`113.1 µA` margin) | Current sense (`69.0 µA` margin) | Current sense (`133.5 µA` margin) | 6T-speed active |
| **Write / SET Energy** | **`1.84 fJ`** | `4.98 pJ` | `5.82 pJ` | `5.15 pJ` | **`0.076 pJ`** (Store) |
| **RESET Energy** | n/a | `0.65 pJ` | **`3.31 pJ`** | `0.46 pJ` | — |
| **Read Energy** | **`0.17 fJ`** | `0.26 pJ` (`9 ns` pulse) | `0.16 pJ` | `0.30 pJ` | — |
| **Standby Leakage** | `0.050 nW` (`I_VDD=0.041 nA`) | **Power-gated (~0)** | **Power-gated (~0)** | **Power-gated (~0)** | **~0 in Power-Off** |
| **Stability / Margin** | Hold **`412.0 mV`**, Read **`204.3 mV`**, Write **`151.8 mV`** | **`46.4×`**, drift `0.000%` | **`28.8×`**, drift `0.019%` | **`54.7×`**, drift `0.000%` | Restores `0.00 V → 0.95 V / 0.01 V` |
| **Layout Area (`0` DRC / LVS Clean)** | `15.78 µm²` (`4.30 × 3.67 µm`) | **`2.90 µm²` (`1.30 × 2.23 µm`, `5.44×` smaller)** | *(same CMOS 1T + BEOL)* | *(same CMOS 1T + BEOL)* | — |

*(Note: Standalone procedural cell layouts include full `Nwell`/tap/pin halos so both cells pass Diva DRC/LVS standalone. Array-level bitcell sharing reduces both proportionally.)*

---

## 2. Key Model-to-Model Findings (VTEAM vs. Stanford-PKU vs. Custom PWL)

| Metric | VTEAM | Stanford-PKU (`HfO_x`) | Custom PWL | Key Takeaway |
| --- | --- | --- | --- | --- |
| **I–V Sweep `R_off / R_on` (`1.5 V, 20 MHz`)** | `100.0×` (`1.0 / 100.0 kΩ`) | **`126.9×`** (`0.87 / 110.2 kΩ`) | `100.0×` (`1.0 / 100.0 kΩ`) | All 3 pass cleanly (`0` errors/warnings, `~0.15 s`) |
| **Unselected `I_peak` @ `1.5 V`** | `1.50 mA` | **`42.90 mA`** | `1.50 mA` | Exposes exponential `sinh` tunneling requiring a 1T selector |
| **1T1R `t_SET` / `t_RST`** | `2.09 / 0.96 ns` | **`0.43 / 0.36 ns`** | `1.95 / 0.45 ns` | Field + Joule acceleration makes Stanford-PKU `4.9×` faster |
| **1T1R `E_RST` (pJ)** | `0.647 pJ` | **`3.310 pJ`** | `0.455 pJ` | **Custom PWL underestimates RESET energy by `7.3×`** vs. Stanford-PKU |
| **1T1R `ΔI_read` (`0.25 V`)** | `113.1 µA` | **`69.0 µA`** | `133.5 µA` | **Custom PWL overestimates sense margin by `1.93×`** |
| **10 ns Read Disturb (LRS/HRS)** | `0.000% / 0.000%` | `0.019% / 0.014%` | `0.000% / 0.000%` | All 3 confirm non-destructive read (`< 1%`) |
| **1T1R Spectre Wall Time** | `0.45 s` | `0.39 s` | `0.37 s` | All 3 converge cleanly in `< 0.5 s` |

---

## 3. Circuit Schematics & Silicon Layouts (`mem_ram_cmp`, Virtuoso IC617)

All schematic and layout captures below were exported directly from Cadence Virtuoso IC617 (`hiExportImage`, native dark canvas) with `NLPLabel` custom symbols, mirrored differential topology, and continuous Manhattan wiring.

### Conventional 6T CMOS SRAM Schematic (`sram_6t`, `CR = 1.75`, `PR = 0.844`)
![6T CMOS SRAM Schematic](docs/images/01_sram_6t_schematic.png)

### 1T1R RRAM Schematics (`M_SEL = 1.2 µm / 45 nm` + 3 Verilog-A Memristor Models)
![1T1R RRAM VTEAM Schematic](docs/images/02_rram_1t1r_vteam_schematic.png)
![1T1R RRAM Stanford-PKU Schematic](docs/images/03_rram_1t1r_stanford_schematic.png)
![1T1R RRAM Custom PWL Schematic](docs/images/04_rram_1t1r_custom_schematic.png)

### 6T2M Non-Volatile SRAM Schematic (`nvsram_6t2m_wired`, 6T Core + Dual VTEAM Memristors)
![6T2M NV-SRAM Schematic](docs/images/05_nvsram_6t2m_schematic.png)

### Silicon Layouts (`gpdk045`, `0` Geometric DRC Errors, LVS Clean)
- **`sram_6t` Layout (`15.7810 µm²`, `4.30 × 3.67 µm`, LVS `6/6` devices, `7/7` nets, `7/7` terminals):**
![6T SRAM Layout](docs/images/06_sram_6t_layout.png)

- **`rram_1t1r_cmos` Layout (`2.8990 µm²`, `1.30 × 2.23 µm`, `5.44×` smaller, LVS `1/1` device, `4/4` nets, `4/4` terminals):**
![1T1R RRAM CMOS Selector and BEOL Pad Layout](docs/images/07_rram_1t1r_cmos_layout.png)

---

## 4. Simulation Results & Benchmark Plots

![Pinched I-V Hysteresis Overlay](results/plots/fig1_memristor_iv_hysteresis.png)
![6T SRAM Butterfly Curve and Read/Write Waveforms](results/plots/fig2_sram6t_snm_waveforms.png)
![1T1R Multi-Model Switching Waveforms](results/plots/fig3_rram1t1r_waveforms.png)
![6T2M NV-SRAM Store, Power-Off and Restore](results/plots/fig4_nvsram_6t2m_cycle.png)
![Model Energy and Delay Benchmark](results/plots/fig5_model_energy_delay_cmp.png)
![Area, Energy and Speed Summary](results/plots/fig6_area_energy_delay_summary.png)

---

## 5. Verification Sign-Off & Repository Structure

- **Schematics (`results/data/mem_ram_cmp_sch_summary.txt`):** `sram_6t`, `rram_1t1r_vteam`, `rram_1t1r_stanford`, `rram_1t1r_custom`, and `nvsram_6t2m_wired` — **all `0 errors, 0 warnings`**.
- **Physical Layouts (`gpdk045`, Diva):**
  - `sram_6t`: **`0` geometric DRC errors**, **LVS Clean (`6/6` devices, `7/7` nets, `7/7` terminals)**, Area = **`15.7810 µm²`**.
  - `rram_1t1r_cmos`: **`0` geometric DRC errors**, **LVS Clean (`1/1` device, `4/4` nets, `4/4` terminals)**, Area = **`2.8990 µm²`**.

```text
├── README.md                              # Executive summary, schematics, layouts & benchmark plots
├── DESIGN_REPORT.md                       # Model equations, sizing, simulation & DRC/LVS report
├── docs/
│   └── images/                            # Exported Virtuoso IC617 schematic & layout PNGs
├── scripts/
│   ├── va/                                # Verilog-A memristor models (VTEAM, Stanford-PKU, Custom)
│   ├── schematics/                        # SKILL schematic/symbol builders & wiring audit
│   ├── layout/                            # Procedural gpdk045 SKILL layout generators
│   ├── verify/                            # Diva DRC/EXT/LVS scripts
│   └── sim/                               # Spectre runner scripts & Python analysis/plotting
└── results/
    ├── data/                              # CSV benchmark tables & DRC/LVS summaries
    └── plots/                             # Matplotlib figures (I-V, SNM, waveforms, summary bars)
```

### Reproducibility
- **Proprietary PDK Notice:** `gpdk045` model cards, OpenAccess libraries, and Diva rule decks are **not redistributed** in this repository. Export `CDS_LIC_FILE` and `LM_LICENSE_FILE` in your shell environment and point PDK paths to your local `gpdk045_v_5_0` installation before running `scripts/sim/run_*.sh`.
- **Plots:** Run `python scripts/sim/plot_summary_bars.py` (Matplotlib/NumPy) to regenerate summary bar charts; `scripts/sim/analyze_mem_ram.py` processes raw Spectre `.tran`/`.dc` exports (excluded via `.gitignore`).

---

## 6. Resume Highlights
- Benchmarked **6T SRAM**, **1T1R RRAM**, and **6T2M NV-SRAM** in Cadence Virtuoso/`gpdk045` (Spectre 15.1.0), demonstrating **`5.44×` smaller layout area** (`2.90` vs. `15.78 µm²`, `0` geometric DRC / LVS Clean) and zero-volt non-volatile restore (`0.076 pJ` store energy) versus **`34.4 ps` / `1.84 fJ`** 6T writes.
- Implemented and verified **three Verilog-A memristor compact models** (**VTEAM**, physics-based **Stanford-PKU `HfO_x`**, and custom PWL threshold) with `0` Spectre warnings, achieving `100×–127×` pinched I–V hysteresis and `< 0.02%` 10 ns read disturb in 1T1R cells.
- Quantified compact-model fidelity impact: showed oversimplified behavioral PWL models underestimate **RESET energy by `7.3×`** (`0.46` vs. `3.31 pJ`) and overestimate **read sense margin by `1.93×`** (`133.5` vs. `69.0 µA`) by omitting `sinh` tunneling and Joule self-heating.
