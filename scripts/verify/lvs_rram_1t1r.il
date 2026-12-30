ddGetObj("gpdk045")
system("mkdir -p /home/work/vlsi_workspace/mem_ram_cmp_proj/verify/lvs_rram_1t1r")
ivLVS(
    "/home/work/vlsi_workspace/mem_ram_cmp_proj/verify/lvs_rram_1t1r"
    "mem_ram_cmp" "rram_1t1r_cmos" "extracted" t
    "mem_ram_cmp" "rram_1t1r_cmos" "schematic" t
    t nil t nil "" t 0 t ""
    "/home/work/gpdk045_v_5_0/diva/divaLVS.rul"
    "" "" nil
)
printf("=== LVS RRAM_1T1R DONE ===\n")
exit()
