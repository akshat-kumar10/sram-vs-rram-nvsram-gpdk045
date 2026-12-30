ddGetObj("gpdk045")
procedure(getPinXY(inst termName)
    let((term pin fig box pt)
        term = dbFindTermByName(inst~>master termName)
        pin  = car(term~>pins)
        fig  = pin~>fig
        box  = fig~>bBox
        pt   = list((caar(box) + caadr(box)) / 2.0 (cadar(box) + cadadr(box)) / 2.0)
        dbTransformPoint(pt inst~>transform)
    )
)
procedure(nwWirePts(cv pts) schCreateWire(cv "draw" "full" pts 0.0625 0.0625 0.0))
procedure(nwWireLabel(cv p1 p2 netName lblPt)
    let((wList wObj)
        wList = nwWirePts(cv list(p1 p2))
        wObj = car(wList)
        when(wObj && netName
            schCreateWireLabel(cv wObj lblPt netName "lowerCenter" "R0" "stick" 0.0625 nil)
        )
        wList
    )
)
procedure(nwPlace(cv lib cell view name xy rot props)
    let((m inst)
        m = dbOpenCellViewByType(lib cell view "" "r")
        when(m
            inst = dbCreateInst(cv m name xy rot)
            foreach(kv props
                dbReplaceProp(inst car(kv) (if (length(kv) >= 3) caddr(kv) "string") cadr(kv))
            )
        )
        inst
    )
)
procedure(nwPin(cv pinName dir xy rot)
    let((pm)
        pm = cond(
            (dir == "input"  dbOpenCellViewByType("basic" "ipin"  "symbol" "" "r"))
            (dir == "output" dbOpenCellViewByType("basic" "opin"  "symbol" "" "r"))
            (t               dbOpenCellViewByType("basic" "iopin" "symbol" "" "r"))
        )
        schCreatePin(cv pm pinName dir nil xy rot)
    )
)
procedure(nwMos(cv isPmos name xy rot wStr lStr)
    nwPlace(cv "gpdk045" (if isPmos "pmos1v" "nmos1v") "symbol" name xy rot
        list(list("fw" wStr) list("w" wStr) list("l" lStr) list("fingers" "1") list("m" "1")))
)

let((cv mp1 mn1 mp2 mn2 mn3 mn4 xML xMR
     pMp1G pMp1S pMp1D pMp1B pMn1G pMn1S pMn1D pMn1B
     pMp2G pMp2S pMp2D pMp2B pMn2G pMn2S pMn2D pMn2B
     pMn3G pMn3S pMn3D pMn3B pMn4G pMn4S pMn4D pMn4B
     pLP pLN pRP pRN yVdd yVss yWl yCtrl res it inst)
    cv = dbOpenCellViewByType("mem_ram_cmp" "nvsram_6t2m_wired" "schematic" "schematic" "w")
    when(cv
        yVdd  =  2.00
        yVss  = -1.25
        yWl   = -0.875
        yCtrl =  3.50

        mp1 = nwMos(cv t   "MP1" list(-1.00  1.25) "MY" "135n" "45n")
        mn1 = nwMos(cv nil "MN1" list(-1.00 -0.375) "MY" "280n" "45n")
        mp2 = nwMos(cv t   "MP2" list( 1.00  1.25) "R0" "135n" "45n")
        mn2 = nwMos(cv nil "MN2" list( 1.00 -0.375) "R0" "280n" "45n")
        mn3 = nwMos(cv nil "MN3" list(-2.375  0.125) "R90" "160n" "45n")
        mn4 = nwMos(cv nil "MN4" list( 2.375  0.125) "R90" "160n" "45n")

        pMp1G = getPinXY(mp1 "G")
        pMp1S = getPinXY(mp1 "S")
        pMp1D = getPinXY(mp1 "D")
        pMp1B = getPinXY(mp1 "B")
        pMn1G = getPinXY(mn1 "G")
        pMn1S = getPinXY(mn1 "S")
        pMn1D = getPinXY(mn1 "D")
        pMn1B = getPinXY(mn1 "B")
        pMp2G = getPinXY(mp2 "G")
        pMp2S = getPinXY(mp2 "S")
        pMp2D = getPinXY(mp2 "D")
        pMp2B = getPinXY(mp2 "B")
        pMn2G = getPinXY(mn2 "G")
        pMn2S = getPinXY(mn2 "S")
        pMn2D = getPinXY(mn2 "D")
        pMn2B = getPinXY(mn2 "B")
        pMn3G = getPinXY(mn3 "G")
        pMn3S = getPinXY(mn3 "S")
        pMn3D = getPinXY(mn3 "D")
        pMn3B = getPinXY(mn3 "B")
        pMn4G = getPinXY(mn4 "G")
        pMn4S = getPinXY(mn4 "S")
        pMn4D = getPinXY(mn4 "D")
        pMn4B = getPinXY(mn4 "B")

        nwWirePts(cv list(list(-3.25 yVdd) list(1.625 yVdd)))
        nwPin(cv "VDD" "inputOutput" list(-3.25 yVdd) "R0")
        nwWirePts(cv list(pMp1S list(car(pMp1S) yVdd)))
        nwWirePts(cv list(pMp2S list(car(pMp2S) yVdd)))
        nwWirePts(cv list(pMp1B list(-1.625 cadr(pMp1B)) list(-1.625 yVdd)))
        nwWirePts(cv list(pMp2B list( 1.625 cadr(pMp2B)) list( 1.625 yVdd)))

        nwWirePts(cv list(list(-3.25 yVss) list(2.00 yVss)))
        nwPin(cv "VSS" "inputOutput" list(-3.25 yVss) "R0")
        nwWirePts(cv list(pMn1S list(car(pMn1S) yVss)))
        nwWirePts(cv list(pMn2S list(car(pMn2S) yVss)))
        nwWirePts(cv list(pMn1B list(-1.625 cadr(pMn1B)) list(-1.625 yVss)))
        nwWirePts(cv list(pMn2B list( 1.625 cadr(pMn2B)) list( 1.625 yVss)))
        nwWirePts(cv list(pMn3B list(car(pMn3B) 0.75) list(-2.00 0.75) list(-2.00 yVss)))
        nwWirePts(cv list(pMn4B list(car(pMn4B) 0.75) list( 2.00 0.75) list( 2.00 yVss)))

        nwWireLabel(cv pMp1D pMn1D "Q"  list(-1.25 0.75))
        nwWireLabel(cv pMp2D pMn2D "QB" list( 1.25 0.75))

        nwWirePts(cv list(pMp1G list(-0.75 cadr(pMp1G)) list(-0.75 cadr(pMn1G)) pMn1G))
        nwWirePts(cv list(pMp2G list( 0.75 cadr(pMp2G)) list( 0.75 cadr(pMn2G)) pMn2G))
        nwWirePts(cv list(list(car(pMp1D) 0.5625) list(0.75 0.5625)))
        nwWirePts(cv list(list(car(pMp2D) 0.1875) list(-0.75 0.1875)))

        nwWirePts(cv list(pMn3S list(car(pMp1D) cadr(pMn3S))))
        nwWirePts(cv list(pMn4D list(car(pMp2D) cadr(pMn4D))))

        nwWirePts(cv list(list(-3.25 yWl) list(car(pMn4G) yWl)))
        nwPin(cv "WL" "input" list(-3.25 yWl) "R0")
        nwWirePts(cv list(pMn3G list(car(pMn3G) yWl)))
        nwWirePts(cv list(pMn4G list(car(pMn4G) yWl)))

        nwWirePts(cv list(pMn3D list(-3.00 cadr(pMn3D)) list(-3.00 2.50)))
        nwPin(cv "BL" "inputOutput" list(-3.00 2.50) "R0")
        nwWirePts(cv list(pMn4S list( 3.00 cadr(pMn4S)) list( 3.00 2.50)))
        nwPin(cv "BLB" "inputOutput" list( 3.00 2.50) "R0")

        xML = nwPlace(cv "mem_ram_cmp" "memristor_vteam" "symbol" "X_ML" list(car(pMp1D) 2.75) "R90" nil)
        xMR = nwPlace(cv "mem_ram_cmp" "memristor_vteam" "symbol" "X_MR" list(car(pMp2D) 2.75) "R90" nil)
        pLP = getPinXY(xML "p")
        pLN = getPinXY(xML "n")
        pRP = getPinXY(xMR "p")
        pRN = getPinXY(xMR "n")

        nwWirePts(cv list(list(car(pMp1D) 0.875) list(-1.8125 0.875) list(-1.8125 2.1875) list(car(pMp1D) 2.1875) pLP))
        nwWirePts(cv list(list(car(pMp2D) 0.875) list( 1.8125 0.875) list( 1.8125 2.1875) list(car(pMp2D) 2.1875) pRP))

        nwWirePts(cv list(list(-3.25 yCtrl) list(car(pRN) yCtrl)))
        nwPin(cv "CTRL" "inputOutput" list(-3.25 yCtrl) "R0")
        nwWirePts(cv list(pLN list(car(pLN) yCtrl)))
        nwWirePts(cv list(pRN list(car(pRN) yCtrl)))

        res = schCheck(cv)
        printf("=== NVSRAM_6T2M_WIRED: errors=%d warnings=%d nets=%d terms=%d ===\n" car(res) cadr(res) length(cv~>nets) length(cv~>terminals))
        foreach(inst cv~>instances
            unless(inst~>libName == "basic"
                printf("  %-8s:", inst~>name)
                foreach(it inst~>instTerms
                    printf(" %s=%s" it~>name it~>net~>name)
                )
                printf("\n")
            )
        )
        dbSave(cv)
        dbClose(cv)
    )
    exit()
)
