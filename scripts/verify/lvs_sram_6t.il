ddGetObj("gpdk045")
system("mkdir -p /home/work/vlsi_workspace/mem_ram_cmp_proj/verify/lvs_sram_6t")
ivLVS(
    "/home/work/vlsi_workspace/mem_ram_cmp_proj/verify/lvs_sram_6t"
    "mem_ram_cmp" "sram_6t" "extracted" t
    "mem_ram_cmp" "sram_6t" "schematic" t
    t nil t nil "" t 0 t ""
    "/home/work/gpdk045_v_5_0/diva/divaLVS.rul"
    "" "" nil
)
printf("=== LVS SRAM_6T DONE ===\n")
exit()
