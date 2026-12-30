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

cat > iv_summary.csv <<'EOF'
model,v_amp,freq_mhz,r_on_meas_ohm,r_off_meas_ohm,ratio_off_on,i_peak_ma,wall_time_s,status
EOF

run_iv() {
    local name=$1 vafile=$2 mod=$3
    cat > tb_iv_${name}.scs <<EOF
simulator lang=spectre
global 0
ahdl_include "${VADIR}/${vafile}"
V_SRC (p 0) vsource type=sine ampl=1.5 freq=20M sinephase=0
X_MEM (p 0) ${mod}
simOpts options reltol=1e-4 vabstol=1e-6 iabstol=1e-12
tran1 tran stop=150n maxstep=0.2n errpreset=moderate
save p V_SRC:p
EOF
    t0=$(python -c "import time; print('%.4f' % time.time())")
    spectre -format psfascii tb_iv_${name}.scs -raw tb_iv_${name}.raw +log tb_iv_${name}.log >/dev/null 2>&1 || true
    t1=$(python -c "import time; print('%.4f' % time.time())")
    python - "${name}" "${t0}" "${t1}" <<'PYEOF'
import os, re, sys
name, t0, t1 = sys.argv[1], float(sys.argv[2]), float(sys.argv[3])
dt = t1 - t0
p = "tb_iv_%s.raw/tran1.tran.tran" % name
if not os.path.exists(p):
    open("iv_summary.csv", "a").write("%s,1.5,20,0,0,0,0,%.3f,FAIL\n" % (name, dt))
    print("FAIL", name)
    sys.exit(0)
txt = open(p).read().split("\nVALUE\n", 1)[1]
blks = re.split(r'"time"\s+', txt)[1:]
ts, vs, is_ = [], [], []
for b in blks:
    t = float(b.splitlines()[0])
    mv = re.search(r'"p"\s+([-+eE0-9.]+)', b)
    mi = re.search(r'"V_SRC:p"\s+([-+eE0-9.]+)', b)
    if mv and mi:
        ts.append(t)
        vs.append(float(mv.group(1)))
        is_.append(-float(mi.group(1)))
# Save CSV (last 2 full cycles: t >= 50n)
out = open("iv_%s.csv" % name, "w")
out.write("time_ns,v_v,i_ma\n")
r_samples = []
for t, v, i in zip(ts, vs, is_):
    if t >= 50e-9:
        out.write("%.4f,%.5f,%.6f\n" % (t*1e9, v, i*1e3))
        if 0.15 <= abs(v) <= 0.35 and abs(i) > 1e-9:
            r_samples.append(abs(v / i))
out.close()
r_on = min(r_samples) if r_samples else 0.0
r_off = max(r_samples) if r_samples else 0.0
ratio = (r_off / r_on) if r_on > 0 else 0.0
ipk = max(abs(x) for x in is_) * 1e3 if is_ else 0.0
row = "%s,1.5,20,%.1f,%.1f,%.2f,%.4f,%.3f,PASS\n" % (name, r_on, r_off, ratio, ipk, dt)
open("iv_summary.csv", "a").write(row)
print(row.strip())
PYEOF
}

run_iv vteam    memristor_vteam.va    memristor_vteam
run_iv stanford memristor_stanford.va memristor_stanford
run_iv custom   memristor_custom.va   memristor_custom
echo "=== IV SWEEP DONE ==="
cat iv_summary.csv
