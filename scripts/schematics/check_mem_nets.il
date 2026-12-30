ddGetObj("gpdk045")
let((sym cv sh inst it)
    foreach(sym '("memristor_vteam" "memristor_stanford" "memristor_custom")
        cv = dbOpenCellViewByType("mem_ram_cmp" sym "symbol" "" "r")
        when(cv
            foreach(sh cv~>shapes
                when(sh~>objType == "label" && sh~>theLabel == "[@instanceName]"
                    printf("SYM %s: label=%s lpp=%L labelType=%s\n" sym sh~>theLabel sh~>lpp sh~>labelType)
                )
            )
            dbClose(cv)
        )
    )
    foreach(cName '("sram_6t" "rram_1t1r_vteam" "nvsram_6t2m")
        cv = dbOpenCellViewByType("mem_ram_cmp" cName "schematic" "" "r")
        when(cv
            printf("=== NETS: %s (nets=%d terms=%d) ===\n" cName length(cv~>nets) length(cv~>terminals))
            foreach(inst cv~>instances
                unless(inst~>libName == "basic"
                    printf("  %-8s:", inst~>name)
                    foreach(it inst~>instTerms
                        printf(" %s=%s" it~>name it~>net~>name)
                    )
                    printf("\n")
                )
            )
            dbClose(cv)
        )
    )
    exit()
)
