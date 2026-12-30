; verify_mem_layouts.il - Build rram_1t1r_cmos schematic, run geom DRC + labeled EXT on sram_6t & rram_1t1r_cmos
procedure(mvCheckCell(libName cellName repPath)
    let((cv tmpCv s errTbl total outP extCv devTbl area bb dx dy)
        cv = dbOpenCellViewByType(libName cellName "layout" "maskLayout" "a")
        when(cv
            bb = cv~>bBox
            dx = caadr(bb) - caar(bb)
            dy = cadadr(bb) - cadar(bb)
            area = dx * dy

            ; Geometric-only DRC on label-free temp copy (avoids gpdk045 drawing-label dubiousData notices)
            tmpCv = dbCopyCellView(cv libName sprintf(nil "%s_gdrc" cellName) "layout" nil nil t)
            foreach(s tmpCv~>shapes
                when(s~>objType == "label"
                    dbDeleteObject(s)
                )
            )
            dbSave(tmpCv)
            ivDRC(?cell tmpCv ?rulesFromUnix t ?rulesFilePath "/home/work/gpdk045_v_5_0/diva/divaDRC.rul" ?full t)
            errTbl = makeTable("mDrc" 0)
            total = 0
            foreach(sh tmpCv~>shapes
                when(sh~>lpp == '("marker" "error")
                    let((msg cur)
                        msg = dbGetPropByName(sh "drcWhy")~>value
                        unless(msg msg = "UNKNOWN")
                        cur = errTbl[msg]
                        unless(cur cur = 0)
                        errTbl[msg] = cur + 1
                        total = total + 1
                        printf("DRC_ERR %s: %s bBox=%L\n" cellName msg sh~>bBox)
                    )
                )
            )
            outP = outfile(repPath "w")
            fprintf(outP "=== GEOM DRC REPORT (gpdk045): %s ===\nBBOX_UM=%.4f x %.4f\nAREA_UM2=%.4f\nTOTAL_GEOM_ERRORS=%d\n" cellName dx dy area total)
            foreach(k errTbl
                fprintf(outP "  [%4d] %s\n" errTbl[k] k)
            )
            when(total == 0 fprintf(outP "  CLEAN: 0 GEOM DRC ERRORS!\n"))
            dbClose(tmpCv)
            ddDeleteObj(ddGetObj(libName sprintf(nil "%s_gdrc" cellName)))

            ; Extract labeled layout for LVS
            ivExtract(?cell cv ?rulesFromUnix t ?rulesFilePath "/home/work/gpdk045_v_5_0/diva/divaEXT.rul" ?full t)
            dbClose(cv)
            extCv = dbOpenCellViewByType(libName cellName "extracted" "" "r")
            when(extCv
                devTbl = makeTable("mDev" 0)
                foreach(inst extCv~>instances
                    let((k)
                        k = sprintf(nil "%s/%s" inst~>libName inst~>cellName)
                        devTbl[k] = devTbl[k] + 1
                    )
                )
                fprintf(outP "EXT_INSTANCES=%d EXT_NETS=%d EXT_TERMINALS=%L\n" length(extCv~>instances) length(extCv~>nets) extCv~>terminals~>name)
                foreach(k devTbl
                    fprintf(outP "  [%4d] %s\n" devTbl[k] k)
                )
                dbClose(extCv)
            )
            close(outP)
            printf("=== %s AREA=%.4f um2 GEOM_DRC=%d ===\n" cellName area total)
        )
    )
)

; Minimal CMOS schematic for 1T1R selector LVS check (BEOL memristor sits above MID Metal3 pad)
procedure(mvStub(cv pt dx dy netName)
    let((p2 wObj)
        p2 = list(car(pt) + dx cadr(pt) + dy)
        wObj = car(schCreateWire(cv "draw" "full" list(pt p2) 0.0625 0.0625 0.0))
        when(wObj schCreateWireLabel(cv wObj p2 netName "lowerLeft" "R0" "stick" 0.05 nil))
        p2
    )
)
procedure(mvPinXY(inst termName)
    let((tm fg bb)
        tm = dbFindTermByName(inst~>master termName)
        fg = car(tm~>pins)~>fig
        bb = fg~>bBox
        dbTransformPoint(list(0.5*(caar(bb)+caadr(bb)) 0.5*(cadar(bb)+cadadr(bb))) inst~>transform)
    )
)
procedure(mvAddPin(cv pinName dir xy)
    let((pm)
        pm = cond(
            (dir == "input"  dbOpenCellViewByType("basic" "ipin"  "symbol" "" "r"))
            (t               dbOpenCellViewByType("basic" "iopin" "symbol" "" "r"))
        )
        schCreatePin(cv pm pinName dir nil xy "R0")
        mvStub(cv xy 0.25 0.0 pinName)
    )
)

ddGetObj("gpdk045")
let((cv m inst res)
    cv = dbOpenCellViewByType("mem_ram_cmp" "rram_1t1r_cmos" "schematic" "schematic" "w")
    when(cv
        mvAddPin(cv "WL"  "input"       list(-2.0 1.5))
        mvAddPin(cv "MID" "inputOutput" list(-2.0 1.0))
        mvAddPin(cv "SL"  "inputOutput" list(-2.0 0.5))
        mvAddPin(cv "VSS" "inputOutput" list(-2.0 0.0))
        m = dbOpenCellViewByType("gpdk045" "nmos1v" "symbol" "" "r")
        inst = dbCreateInst(cv m "M_SEL" list(0.5 0.5) "R0")
        dbReplaceProp(inst "fw" "string" "1.2u")
        dbReplaceProp(inst "w"  "string" "1.2u")
        dbReplaceProp(inst "l"  "string" "45n")
        dbReplaceProp(inst "fingers" "string" "1")
        dbReplaceProp(inst "m"  "string" "1")
        mvStub(cv mvPinXY(inst "G") -0.25 0.0 "WL")
        mvStub(cv mvPinXY(inst "D")  0.25 0.0 "MID")
        mvStub(cv mvPinXY(inst "S")  0.25 0.0 "SL")
        mvStub(cv mvPinXY(inst "B")  0.375 0.0 "VSS")
        res = schCheck(cv)
        dbSave(cv)
        dbClose(cv)
        printf("=== RRAM_1T1R_CMOS SCH errors=%d warnings=%d ===\n" car(res) cadr(res))
    )
    mvCheckCell("mem_ram_cmp" "sram_6t"        "/home/work/vlsi_workspace/mem_ram_cmp_proj/verify/drc_ext_sram_6t.txt")
    mvCheckCell("mem_ram_cmp" "rram_1t1r_cmos" "/home/work/vlsi_workspace/mem_ram_cmp_proj/verify/drc_ext_rram_1t1r_cmos.txt")
    exit()
)
