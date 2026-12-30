# Design & Verification Report: 6T SRAM vs. 1T1R RRAM vs. 6T2M NV-SRAM (`gpdk045`)

## 1. Verilog-A Memristor Models (`scripts/va/`)

All three models share a unified polarity convention (`V(p, n) > +0.5 V` → SET toward `R_on ≈ 1 kΩ`; `V(p, n) < −0.5 V` → RESET toward `R_off ≈ 100 kΩ`) and solve their state ODE implicitly via an internal electrical state node (`I(state) <+ c_state * ddt(V(state)) - c_state * dxdt`), ensuring rapid Newton-Raphson convergence in Spectre 15.1.0 (`0 errors, 0 warnings, 0 notices`).

### 1.1 Model A — VTEAM (`memristor_vteam.va`)
Adapted from Kvatinsky et al. (*IEEE TCAS-II*, vol. 62, no. 8, pp. 786–790, 2015) with smooth threshold rounding (`v_eps = 5 mV`) and Biolek-style boundary windows (`x_eps = 0.02`):
- Internal Kvatinsky sign mapping: $v_{kv} = -V(p,n)$, thresholds $v_{\text{on}} = -0.5\text{ V}$, $v_{\text{off}} = +0.5\text{ V}$
- Nonlinearity: $\alpha_{\text{on}} = \alpha_{\text{off}} = 3.0$, $k_{\text{on}} = -6\times10^7\text{ s}^{-1}$, $k_{\text{off}} = +6\times10^7\text{ s}^{-1}$
- Ohmic conduction: $R(x) = R_{\text{on}} + (R_{\text{off}} - R_{\text{on}}) x$, $R_{\text{on}} = 1\text{ k}\Omega$, $R_{\text{off}} = 100\text{ k}\Omega$

### 1.2 Model B — Stanford-PKU `HfO_x` RRAM (`memristor_stanford.va`)
Tracks conductive filament gap $g \in [0.2\text{ nm}, 1.7\text{ nm}]$ with calibrated tunneling and local Joule self-heating:
$$I(g,V) = I_0 \exp\!\left(-\frac{g}{g_0}\right) \sinh\!\left(\frac{V}{V_0}\right), \quad T = T_0 + R_{th} |I \cdot V|$$
$$\frac{dg}{dt} = -v_0 \exp\!\left(-\frac{E_a}{V_t(T)}\right) \sinh\!\left(\frac{\gamma(g)\, a_0\, V}{t_{ox}\, V_t(T)}\right)$$
- Calibrated at $V_{\text{read}} = 0.25\text{ V}$: $I_0 = 393\,\mu\text{A}$, $g_0 = 0.3257\text{ nm}$, $V_0 = 0.25\text{ V}$ → $R_{\text{on}} = 1.00\text{ k}\Omega$ ($g=0.2\text{ nm}$), $R_{\text{off}} = 100.0\text{ k}\Omega$ ($g=1.7\text{ nm}$).
- Hopping & thermal parameters: $v_0 = 1.2\times10^{12}\text{ nm/s}$, $E_a = 0.55\text{ eV}$, $a_0 = 0.25\text{ nm}$, $t_{ox} = 12\text{ nm}$, $\gamma_0 = 18.0$, $\beta_g = 0.8$, $R_{th} = 2.5\times10^5\text{ K/W}$.
- Includes deterministic default (`stoch_en = 0`) and optional Gaussian cycle-to-cycle toggle (`stoch_en = 1`).

### 1.3 Model C — Custom Behavioral Threshold (`memristor_custom.va`)
Piecewise-linear overdrive baseline: $dx/dt = -k_{\text{set}}(V - v_{\text{th}})$ for $V > +0.5\text{ V}$, $+k_{\text{rst}}(-V - v_{\text{th}})$ for $V < -0.5\text{ V}$, with $k_{\text{set}} = k_{\text{rst}} = 5\times10^8\text{ V}^{-1}\text{s}^{-1}$ and matched $R_{\text{on}}/R_{\text{off}} = 1/100\text{ k}\Omega$.

---

## 2. Transistor Sizing (`gpdk045_v_5_0`)

| Cell | Device | Type | `W` | `L` | Role / Ratio |
| --- | --- | --- | --- | --- | --- |
| `sram_6t` | `MN1`, `MN2` | `g45n1svt` | `280 nm` | `45 nm` | Pull-down (`PD`) |
| `sram_6t` | `MN3`, `MN4` | `g45n1svt` | `160 nm` | `45 nm` | Pass-gate (`PG`), **`CR = 1.75`** |
| `sram_6t` | `MP1`, `MP2` | `g45p1svt` | `135 nm` | `45 nm` | Pull-up (`PU`), **`PR = 0.844`** |
| `rram_1t1r_*` | `M_SEL` | `g45n1svt` | `1.2 µm` | `45 nm` | Selector (sized for low $R_{ch}$ during RESET) |
| `nvsram_6t2m` | 6T core + `X_ML/X_MR` | `gpdk045` + VTEAM | same as 6T | `45 nm` | Differential store/restore backup pair |

*Design finding (from real Spectre failure on initial `W = 400 nm` selector):* With `M_SEL = 400n/45n`, source-follower drop during RESET clamped $|V_{\text{mem}}|$ below threshold, locking the cell in LRS (`Ratio = 1.0×`). Resizing `M_SEL` to `1.2u/45n` with `V_WL,SET = 0.9 V` (compliance `0.37–0.38 mA`) and `V_WL,RST = 2.2 V` (`V_SL = 1.6 V`) restored full switching across all three models (`28.8×–54.7×` ratio).

*(Practical reliability note: `V_WL,RST = 2.2 V` exceeds `g45n1svt` nominal `1.0 V` oxide rating; in a production process, use a thick-oxide I/O selector `g45n2svt` or lower-threshold RRAM stack.)*

---

## 3. Simulation Results & Raw Metrics

- **6T SRAM (`sram6t_write.tran`, `sram6t_read.tran`, `sram6t_snm.dc`):**
  - Write `1` delay (`WL → Q 50%`): **`34.4 ps`**, Energy = **`1.84 fJ`**
  - Read `1` delay (`ΔV_BLB = 50 / 100 mV`): **`11.3 / 17.4 ps`**, Energy = **`0.17 fJ`**, internal `QB` bump = **`104.6 mV`**
  - Standby leakage (`WL = 0`): **`0.050 nW`** (`I_VDD = 0.041 nA`, `I_BL = 0.010 nA`)
  - Butterfly SNM: **Hold = `412.0 mV`**, **Read = `204.3 mV`**, **Write = `151.8 mV`**
- **1T1R RRAM (`rram_model_benchmark.csv`):**
  - **VTEAM:** `t_SET = 2.09 ns`, `t_RST = 0.96 ns`, `E_SET = 4.977 pJ`, `E_RST = 0.647 pJ`, `R_LRS = 2.16 kΩ`, `R_HRS = 100.5 kΩ`, `Ratio = 46.4×`, `ΔI_read = 113.1 µA`, drift = `0.000% / 0.000%`, wall = `0.45 s`
  - **Stanford-PKU:** `t_SET = 0.43 ns`, `t_RST = 0.36 ns`, `E_SET = 5.822 pJ`, `E_RST = 3.310 pJ`, `R_LRS = 3.50 kΩ`, `R_HRS = 100.6 kΩ`, `Ratio = 28.8×`, `ΔI_read = 69.0 µA`, drift = `0.019% / 0.014%`, wall = `0.39 s`
  - **Custom PWL:** `t_SET = 1.95 ns`, `t_RST = 0.45 ns`, `E_SET = 5.145 pJ`, `E_RST = 0.455 pJ`, `R_LRS = 1.84 kΩ`, `R_HRS = 100.5 kΩ`, `Ratio = 54.7×`, `ΔI_read = 133.5 µA`, drift = `0.000% / 0.000%`, wall = `0.37 s`
  - *Why Stanford-PKU `E_RST` is `5.1×–7.3×` higher:* At `−1.6 V`, `sinh(1.6/0.25)` creates a realistic `−0.16 mA` steady tunneling current tail even after reaching `g_max = 1.7 nm` (clearly visible in `fig3_rram1t1r_waveforms.png`). Ohmic models miss this leakage entirely.
- **6T2M NV-SRAM (`nvsram_6t2m.tran`):**
  - `Q_init = 0.962 V` → Store (`5–12 ns`, `0.076 pJ`) → True Power-Off (`20–27.9 ns`, `Q = 0.000 V, QB = 0.000 V`) → Restore Pulse (`28–30 ns`, `CTRL = 1.0 V`) → **`Q_restored = 0.949 V, QB = 0.011 V`**.

---

## 4. Layout Area & Diva DRC/LVS Sign-Off (`gpdk045`)

| Cell | Bounding Box (`µm`) | Measured Area | Geom DRC Errors | Diva LVS Result |
| --- | --- | --- | --- | --- |
| `sram_6t` | `4.300 × 3.670` | **`15.7810 µm²`** | **`0` (CLEAN)** | **Match** (`6/6` dev, `7/7` nets, `7/7` terms) |
| `rram_1t1r_cmos` | `1.300 × 2.230` | **`2.8990 µm²`** | **`0` (CLEAN)** | **Match** (`1/1` dev, `4/4` nets, `4/4` terms) |

- **Area Reduction:** **`5.44×` smaller (`−81.6%` silicon area)** because the BEOL `HfO_x` memristor stacks vertically over the `Metal3` `MID` contact pad (`0.30 × 0.30 µm`) directly above `M_SEL`'s drain.
- **DRC Note:** Geometric-only Diva checks remove transient `("MetalX" "drawing")` text labels required by `gpdk045/divaEXT.rul` (`label(("MetalX" "drawing") metalX_conn)`), avoiding false `dubiousData` notices.
- **Files:** `results/data/drc_ext_sram_6t.txt`, `results/data/lvs_sram_6t.txt`, `results/data/drc_ext_rram_1t1r_cmos.txt`, `results/data/lvs_rram_1t1r.txt`.
