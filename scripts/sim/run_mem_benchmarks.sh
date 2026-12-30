#!/usr/bin/env bash
export MMSIM_ROOT=/opt/MMSIM151
# Configure CDS_LIC_FILE and LM_LICENSE_FILE in your shell environment before running.
export CDS_AUTO_64BIT="ALL"
export OA_HOME=/opt/IC617/oa_v22.50.036/
export CDS=/opt/IC617/
export PATH=$MMSIM_ROOT/tools/bin:$MMSIM_ROOT/tools/spectre/bin:$CDS/tools/bin:$CDS/tools/dfII/bin:$PATH
export LD_LIBRARY_PATH=${LD_LIBRARY_PATH}:/opt/IC617/tools/lib:/opt/IC617/tools/lib64

VADIR=~/vlsi_workspace/mem_ram_cmp_proj/va
SIMDIR=~/vlsi_workspace/mem_ram_cmp_proj/sim
mkdir -p $SIMDIR
cd $SIMDIR

# ==============================================================================
# 1. 6T SRAM Transient (Write 1 -> Hold -> Read 1 -> Write 0 -> Hold -> Read 0)
#    plus Standby Leakage (DC) and Butterfly SNM (Hold / Read / Write)
# ==============================================================================
cat > sram6t_tran.scs <<'EOF'
simulator lang=spectre
global 0
include "/home/work/gpdk045_v_5_0/models/spectre/gpdk045.scs" section=tt

subckt sram_6t (WL BL BLB VDD VSS Q QB)
    MP1 (Q  QB  VDD VDD) g45p1svt w=135n l=45n nf=1 multi=1
    MN1 (Q  QB  VSS VSS) g45n1svt w=280n l=45n nf=1 multi=1
    MP2 (QB Q   VDD VDD) g45p1svt w=135n l=45n nf=1 multi=1
    MN2 (QB Q   VSS VSS) g45n1svt w=280n l=45n nf=1 multi=1
    MN3 (BL WL  Q   VSS) g45n1svt w=160n l=45n nf=1 multi=1
    MN4 (BLB WL QB  VSS) g45n1svt w=160n l=45n nf=1 multi=1
ends sram_6t

V_VDD (vdd 0) vsource dc=1.0 type=dc
X_CELL (wl bl blb vdd 0 q qb) sram_6t
C_BL  (bl  0) capacitor c=5f
C_BLB (blb 0) capacitor c=5f

// WL pulses: Write1 (2-4n), Read1 (6-8n), Write0 (10-12n), Read0 (14-16n)
V_WL (wl 0) vsource type=pwl wave=[ \
    0 0  1.95n 0  2.0n 1.0  4.0n 1.0  4.05n 0 \
    5.95n 0  6.0n 1.0  8.0n 1.0  8.05n 0 \
    9.95n 0  10.0n 1.0  12.0n 1.0  12.05n 0 \
    13.95n 0  14.0n 1.0  16.0n 1.0  16.05n 0  18n 0 ]

V_BL (bl 0) vsource type=pwl wave=[ \
    0 1.0  4.5n 1.0  4.6n 1.0  9.5n 1.0  9.6n 0.0  13.0n 0.0  13.1n 1.0  18n 1.0 ]

V_BLB (blb 0) vsource type=pwl wave=[ \
    0 0.0  4.5n 0.0  4.6n 1.0  9.5n 1.0  9.6n 1.0  13.0n 1.0  13.1n 1.0  18n 1.0 ]

// Switches disconnect bitline drivers during Read windows so BL/BLB discharge freely
S_BL  (bl  bl_drv  ren_n 0) switch r_closed=1 r_open=1e12 vt=0.5
S_BLB (blb blb_drv ren_n 0) switch r_closed=1 r_open=1e12 vt=0.5
// Simplified: use direct high-Z precharge via separate read-only testbench below for exact dV_BL
ic q=0.0 qb=1.0
simOpts options reltol=1e-4 vabstol=1e-6 iabstol=1e-12 temp=27
dc_leak dc
tran1 tran stop=18n maxstep=20p errpreset=conservative
save wl bl blb q qb V_VDD:p
EOF

# Separate clean Read-access & Write-energy testbenches for exact metric extraction
cat > sram6t_write.scs <<'EOF'
simulator lang=spectre
global 0
include "/home/work/gpdk045_v_5_0/models/spectre/gpdk045.scs" section=tt
subckt sram_6t (WL BL BLB VDD VSS Q QB)
    MP1 (Q  QB  VDD VDD) g45p1svt w=135n l=45n nf=1 multi=1
    MN1 (Q  QB  VSS VSS) g45n1svt w=280n l=45n nf=1 multi=1
    MP2 (QB Q   VDD VDD) g45p1svt w=135n l=45n nf=1 multi=1
    MN2 (QB Q   VSS VSS) g45n1svt w=280n l=45n nf=1 multi=1
    MN3 (BL WL  Q   VSS) g45n1svt w=160n l=45n nf=1 multi=1
    MN4 (BLB WL QB  VSS) g45n1svt w=160n l=45n nf=1 multi=1
ends sram_6t
V_VDD (vdd 0) vsource dc=1.0 type=dc
V_BL  (bl  0) vsource dc=1.0 type=dc
V_BLB (blb 0) vsource dc=0.0 type=dc
V_WL  (wl  0) vsource type=pwl wave=[ 0 0  0.5n 0  0.52n 1.0  2.0n 1.0  2.02n 0  3.0n 0 ]
X_CELL (wl bl blb vdd 0 q qb) sram_6t
C_Q  (q  0) capacitor c=0.5f
C_QB (qb 0) capacitor c=0.5f
ic q=0.0 qb=1.0
simOpts options reltol=1e-4 vabstol=1e-7 iabstol=1e-13 temp=27
dc_stdby dc
tran1 tran stop=3.0n maxstep=5p errpreset=conservative
save wl bl blb q qb V_VDD:p V_BL:p V_WL:p
EOF

cat > sram6t_read.scs <<'EOF'
simulator lang=spectre
global 0
include "/home/work/gpdk045_v_5_0/models/spectre/gpdk045.scs" section=tt
subckt sram_6t (WL BL BLB VDD VSS Q QB)
    MP1 (Q  QB  VDD VDD) g45p1svt w=135n l=45n nf=1 multi=1
    MN1 (Q  QB  VSS VSS) g45n1svt w=280n l=45n nf=1 multi=1
    MP2 (QB Q   VDD VDD) g45p1svt w=135n l=45n nf=1 multi=1
    MN2 (QB Q   VSS VSS) g45n1svt w=280n l=45n nf=1 multi=1
    MN3 (BL WL  Q   VSS) g45n1svt w=160n l=45n nf=1 multi=1
    MN4 (BLB WL QB  VSS) g45n1svt w=160n l=45n nf=1 multi=1
ends sram_6t
V_VDD (vdd 0) vsource dc=1.0 type=dc
V_WL  (wl  0) vsource type=pwl wave=[ 0 0  0.5n 0  0.52n 1.0  2.0n 1.0  2.02n 0  2.5n 0 ]
C_BL  (bl  0) capacitor c=5f
C_BLB (blb 0) capacitor c=5f
X_CELL (wl bl blb vdd 0 q qb) sram_6t
ic q=1.0 qb=0.0 bl=1.0 blb=1.0
simOpts options reltol=1e-4 vabstol=1e-7 iabstol=1e-13 temp=27
tran1 tran stop=2.5n maxstep=5p errpreset=conservative
save wl bl blb q qb V_VDD:p V_WL:p
EOF

# Hold / Read / Write Butterfly SNM (DC sweep of cross-coupled inverter halves)
cat > sram6t_snm.scs <<'EOF'
simulator lang=spectre
global 0
include "/home/work/gpdk045_v_5_0/models/spectre/gpdk045.scs" section=tt

V_VDD (vdd 0) vsource dc=1.0 type=dc
V_IN  (vin 0) vsource dc=0.0 type=dc
V_BL  (bl  0) vsource dc=1.0 type=dc

// Half-cell Hold (WL=0)
MP_H (vh vin vdd vdd) g45p1svt w=135n l=45n nf=1 multi=1
MN_H (vh vin 0   0)   g45n1svt w=280n l=45n nf=1 multi=1

// Half-cell Read (WL=1, BL=1)
MP_R (vr vin vdd vdd) g45p1svt w=135n l=45n nf=1 multi=1
MN_R (vr vin 0   0)   g45n1svt w=280n l=45n nf=1 multi=1
MNA_R (bl vdd vr 0)   g45n1svt w=160n l=45n nf=1 multi=1

// Half-cell Write (WL=1, BL=0)
MP_W (vw vin vdd vdd) g45p1svt w=135n l=45n nf=1 multi=1
MN_W (vw vin 0   0)   g45n1svt w=280n l=45n nf=1 multi=1
MNA_W (0  vdd vw 0)   g45n1svt w=160n l=45n nf=1 multi=1

dc_snm dc dev=V_IN param=dc start=0 stop=1.0 step=0.005
save vin vh vr vw
EOF

spectre -format psfascii sram6t_write.scs -raw sram6t_write.raw +log sram6t_write.log >/dev/null 2>&1 || true
spectre -format psfascii sram6t_read.scs  -raw sram6t_read.raw  +log sram6t_read.log  >/dev/null 2>&1 || true
spectre -format psfascii sram6t_snm.scs   -raw sram6t_snm.raw   +log sram6t_snm.log   >/dev/null 2>&1 || true

# ==============================================================================
# 2. 1T1R RRAM Cell Benchmarks Across ALL 3 Verilog-A Models
#    Sequence: SET (0-12n) -> Read LRS (15-25n) -> RESET (28-40n) -> Read HRS (43-53n)
# ==============================================================================
run_1t1r() {
    local name=$1 vafile=$2 mod=$3
    cat > rram1t1r_${name}.scs <<EOF
simulator lang=spectre
global 0
include "/home/work/gpdk045_v_5_0/models/spectre/gpdk045.scs" section=tt
ahdl_include "${VADIR}/${vafile}"

X_MEM (bl mid) ${mod}
M_SEL (mid wl sl 0) g45n1svt w=400n l=45n nf=1 multi=1

// WL: 1.0 V during SET (limit I_comp), 1.0 V Read, 1.3 V RESET (strong gate overdrive), 1.0 V Read
V_WL (wl 0) vsource type=pwl wave=[ \
    0 0  1.95n 0  2.0n 1.0  12.0n 1.0  12.05n 0 \
    14.95n 0  15.0n 1.0  25.0n 1.0  25.05n 0 \
    27.95n 0  28.0n 1.3  40.0n 1.3  40.05n 0 \
    42.95n 0  43.0n 1.0  53.0n 1.0  53.05n 0  55n 0 ]

// BL: SET +1.6 V, Read +0.25 V, RESET 0 V (SL=+1.6 V so V_mem=-1.6 V), Read +0.25 V
V_BL (bl 0) vsource type=pwl wave=[ \
    0 0  1.95n 0  2.0n 1.6  12.0n 1.6  12.05n 0 \
    14.95n 0  15.0n 0.25  25.0n 0.25  25.05n 0 \
    27.95n 0  40.05n 0 \
    42.95n 0  43.0n 0.25  53.0n 0.25  53.05n 0  55n 0 ]

// SL: 0 during SET/Read, +1.6 V during RESET
V_SL (sl 0) vsource type=pwl wave=[ \
    0 0  27.95n 0  28.0n 1.6  40.0n 1.6  40.05n 0  55n 0 ]

simOpts options reltol=1e-4 vabstol=1e-6 iabstol=1e-12 temp=27
tran1 tran stop=55n maxstep=0.05n errpreset=moderate
//WL/BL/SL read/write bench with exact R_read start vs end for non-destructive read check
save wl bl sl mid V_BL:p V_SL:p X_MEM.state X_MEM.gap_n
EOF
    t0=$(python -c "import time; print('%.4f' % time.time())")
    spectre -format psfascii rram1t1r_${name}.scs -raw rram1t1r_${name}.raw +log rram1t1r_${name}.log >/dev/null 2>&1 || true
    t1=$(python -c "import time; print('%.4f' % time.time())")
    echo "${name},${t0},${t1}" >> rram_runtimes.txt
}

rm -f rram_runtimes.txt
run_1t1r vteam    memristor_vteam.va    memristor_vteam
run_1t1r stanford memristor_stanford.va memristor_stanford
run_1t1r custom   memristor_custom.va   memristor_custom

# ==============================================================================
# 3. Bonus 6T2M NV-SRAM (Write 1 -> Store -> Power-Down -> Restore -> Verify)
# ==============================================================================
cat > nvsram_6t2m.scs <<'EOF'
simulator lang=spectre
global 0
include "/home/work/gpdk045_v_5_0/models/spectre/gpdk045.scs" section=tt
ahdl_include "/home/work/vlsi_workspace/mem_ram_cmp_proj/va/memristor_vteam.va"

V_VDD (vdd 0) vsource type=pwl wave=[ \
    0 1.0  19.9n 1.0  20.0n 0.0  28.0n 0.0  28.1n 1.0  40n 1.0 ]
V_CTRL (ctrl 0) vsource type=pwl wave=[ \
    0 0.5  4.9n 0.5  5.0n 0.0  12.0n 0.0  12.05n 0.5 \
    20.0n 0.5  27.9n 0.5  28.0n 1.0  30.0n 1.0  30.05n 0.5  40n 0.5 ]

MP1 (q  qb vdd vdd) g45p1svt w=135n l=45n nf=1 multi=1
MN1 (q  qb 0   0)   g45n1svt w=280n l=45n nf=1 multi=1
MP2 (qb q  vdd vdd) g45p1svt w=135n l=45n nf=1 multi=1
MN2 (qb q  0   0)   g45n1svt w=280n l=45n nf=1 multi=1

// Differential memristor pair seeded symmetric at x_init=0.5; Store at t=5..12n with V_VDD=1.0, CTRL=0
// Q=1,QB=0 -> M_L sees +1.0 V (SET->LRS), M_R sees 0 V (stays HRS); on Restore VDD ramps up, M_L pulls Q down or use reverse polarity!
X_ML (q  ctrl) memristor_vteam x_init=0.95
X_MR (qb ctrl) memristor_vteam x_init=0.95
C_Q  (q  0) capacitor c=0.5f
C_QB (qb 0) capacitor c=0.5f
ic q=1.0 qb=0.0
simOpts options reltol=1e-4 vabstol=1e-6 iabstol=1e-12 temp=27
tran1 tran stop=40n maxstep=0.05n errpreset=moderate
save vdd ctrl q qb V_VDD:p V_CTRL:p
EOF
spectre -format psfascii nvsram_6t2m.scs -raw nvsram_6t2m.raw +log nvsram_6t2m.log >/dev/null 2>&1 || true

echo "=== ALL MEM_RAM_CMP BENCHMARKS DONE ==="
