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
cd $SIMDIR

# 1T1R with properly sized selector W=1.2u/45n (so R_on_sel << R_on_mem during RESET!)
# SET (2-12n): WL=0.9V (I_comp), BL=+1.6V, SL=0V
# Read LRS (15-25n): WL=1.0V, BL=+0.25V, SL=0V
# RESET (28-40n): WL=2.0V, SL=+1.6V, BL=0V  (strong RESET overdrive so V_mem < -1.0 V!)
# Read HRS (43-53n): WL=1.0V, BL=+0.25V, SL=0V
rm -f rram_runtimes.txt
run_1t1r() {
    local name=$1 vafile=$2 mod=$3
    cat > rram1t1r_${name}.scs <<EOF
simulator lang=spectre
global 0
include "/home/work/gpdk045_v_5_0/models/spectre/gpdk045.scs" section=tt
ahdl_include "${VADIR}/${vafile}"

X_MEM (bl mid) ${mod}
M_SEL (mid wl sl 0) g45n1svt w=1.2u l=45n nf=1 multi=1

V_WL (wl 0) vsource type=pwl wave=[ \
    0 0  1.95n 0  2.0n 0.9  12.0n 0.9  12.05n 0 \
    14.95n 0  15.0n 1.0  25.0n 1.0  25.05n 0 \
    27.95n 0  28.0n 2.2  40.0n 2.2  40.05n 0 \
    42.95n 0  43.0n 1.0  53.0n 1.0  53.05n 0  55n 0 ]

V_BL (bl 0) vsource type=pwl wave=[ \
    0 0  1.95n 0  2.0n 1.6  12.0n 1.6  12.05n 0 \
    14.95n 0  15.0n 0.25  25.0n 0.25  25.05n 0 \
    27.95n 0  40.05n 0 \
    42.95n 0  43.0n 0.25  53.0n 0.25  53.05n 0  55n 0 ]

V_SL (sl 0) vsource type=pwl wave=[ \
    0 0  27.95n 0  28.0n 1.6  40.0n 1.6  40.05n 0  55n 0 ]

simOpts options reltol=1e-4 vabstol=1e-6 iabstol=1e-12 temp=27
tran1 tran stop=55n maxstep=0.05n errpreset=moderate
save wl bl sl mid V_BL:p V_SL:p
EOF
    t0=$(python -c "import time; print('%.4f' % time.time())")
    spectre -format psfascii rram1t1r_${name}.scs -raw rram1t1r_${name}.raw +log rram1t1r_${name}.log >/dev/null 2>&1 || true
    t1=$(python -c "import time; print('%.4f' % time.time())")
    echo "${name},${t0},${t1}" >> rram_runtimes.txt
}

run_1t1r vteam    memristor_vteam.va    memristor_vteam
run_1t1r stanford memristor_stanford.va memristor_stanford
run_1t1r custom   memristor_custom.va   memristor_custom

# 6T2M NV-SRAM with TRUE power-off (VDD=0, CTRL=0 during 20..27.9 ns -> Q & QB collapse to 0 V!)
cat > nvsram_6t2m.scs <<'EOF'
simulator lang=spectre
global 0
include "/home/work/gpdk045_v_5_0/models/spectre/gpdk045.scs" section=tt
ahdl_include "/home/work/vlsi_workspace/mem_ram_cmp_proj/va/memristor_vteam.va"

V_VDD (vdd 0) vsource type=pwl wave=[ \
    0 1.0  19.9n 1.0  20.0n 0.0  27.9n 0.0  28.0n 1.0  40n 1.0 ]
V_CTRL (ctrl 0) vsource type=pwl wave=[ \
    0 0.5  4.9n 0.5  5.0n 0.0  12.0n 0.0  12.05n 0.5 \
    19.9n 0.5  20.0n 0.0  27.9n 0.0  28.0n 1.0  30.0n 1.0  30.05n 0.5  40n 0.5 ]

MP1 (q  qb vdd vdd) g45p1svt w=135n l=45n nf=1 multi=1
MN1 (q  qb 0   0)   g45n1svt w=280n l=45n nf=1 multi=1
MP2 (qb q  vdd vdd) g45p1svt w=135n l=45n nf=1 multi=1
MN2 (qb q  0   0)   g45n1svt w=280n l=45n nf=1 multi=1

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
echo "=== FIXED 1T1R + 6T2M DONE ==="
