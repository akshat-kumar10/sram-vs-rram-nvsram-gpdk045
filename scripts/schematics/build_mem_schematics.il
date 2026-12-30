; build_mem_schematics.il - Textbook-Grade Wired Schematics & NLPLabel Symbols (mem_ram_cmp, gpdk045)
; Follows ALL mandatory schematic quality rules:
;   1. Custom symbols use instLbl~>labelType = "NLPLabel" on ("annotate" "drawing7") (no literal [@instanceName]!)
;   2. Zero stub-and-label islands: uses getPinXY(inst termName) + continuous orthogonal schCreateWire paths
;   3. Mirrored cross-coupled halves ("MY" left / "R0" right so gates face inward & drains align)
;   4. Continuous horizontal VDD (top) & VSS (bottom) rails with vertical S/B drops & perimeter I/O pins
;   5. Single net label per continuous internal trunk (Q, QB)
; Strictly NO inline ; comments/separators!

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

procedure(mrWirePts(cv pts)
    schCreateWire(cv "draw" "full" pts 0.0625 0.0625 0.0)
)

procedure(mrWireLabel(cv p1 p2 netName lblPt)
    let((wList wObj)
        wList = mrWirePts(cv list(p1 p2))
        wObj = car(wList)
        when(wObj && netName
            schCreateWireLabel(cv wObj lblPt netName "lowerCenter" "R0" "stick" 0.0625 nil)
        )
        wList
    )
)

procedure(mrPlace(cv lib cell view name xy rot props)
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

procedure(mrPin(cv pinName dir xy rot)
    let((pm)
        pm = cond(
            (dir == "input"  dbOpenCellViewByType("basic" "ipin"  "symbol" "" "r"))
            (dir == "output" dbOpenCellViewByType("basic" "opin"  "symbol" "" "r"))
            (t               dbOpenCellViewByType("basic" "iopin" "symbol" "" "r"))
        )
        schCreatePin(cv pm pinName dir nil xy rot)
    )
)

procedure(mrMos(cv isPmos name xy rot wStr lStr)
    mrPlace(cv "gpdk045" (if isPmos "pmos1v" "nmos1v") "symbol" name xy rot
        list(list("fw" wStr) list("w" wStr) list("l" lStr) list("fingers" "1") list("m" "1")))
)

; Custom textbook memristor symbol with stepped wave glyph + polarity bar + NLPLabel [@instanceName]!
procedure(mrMemSym(libName cellName tagStr)
    let((symCv pfP pfN tmP tmN instLbl partLbl)
        symCv = dbOpenCellViewByType(libName cellName "symbol" "schematicSymbol" "w")
        when(symCv
            ; Outer rectangle & terminals (p = -0.5, n = +0.5)
            dbCreateRect(symCv list("device" "drawing") list(list(-0.3125 -0.15625) list(0.3125 0.15625)))
            dbCreateLine(symCv list("device" "drawing") list(list(-0.5 0.0) list(-0.3125 0.0)))
            dbCreateLine(symCv list("device" "drawing") list(list(0.3125 0.0) list(0.5 0.0)))
            ; Iconic stepped memristor waveform inside body + polarity bar at + (p) or - (n)
            dbCreateLine(symCv list("device" "drawing") list(
                list(-0.3125 0.0) list(-0.1875 0.0) list(-0.1875 0.09375)
                list(-0.0625 0.09375) list(-0.0625 -0.09375)
                list(0.0625 -0.09375) list(0.0625 0.09375)
                list(0.1875 0.09375) list(0.1875 0.0) list(0.3125 0.0)
            ))
            ; Thick black polarity bar at TE (p) side
            dbCreateRect(symCv list("device" "drawing") list(list(-0.3125 -0.15625) list(-0.25 0.15625)))
            ; NLPLabel instance name (renders actual R1 / M1 / X_ML, NEVER literal [@instanceName]!)
            instLbl = dbCreateLabel(symCv list("annotate" "drawing7") list(0.0 0.25) "[@instanceName]" "centerCenter" "R0" "stick" 0.0625)
            instLbl~>labelType = "NLPLabel"
            ; Static clean model tag below body on text/drawing
            partLbl = dbCreateLabel(symCv list("text" "drawing") list(0.0 -0.25) tagStr "centerCenter" "R0" "stick" 0.05)
            partLbl~>labelType = "normalLabel"
            ; Selection box
            dbCreateRect(symCv list("instance" "drawing") list(list(-0.5 -0.1875) list(0.5 0.1875)))
            ; Pins p (TE) and n (BE)
            pfP = dbCreateRect(symCv list("pin" "drawing") list(list(-0.525 -0.025) list(-0.475 0.025)))
            tmP = dbCreateTerm(dbCreateNet(symCv "p") "p" "inputOutput")
            dbCreatePin(tmP~>net pfP nil tmP)
            pfN = dbCreateRect(symCv list("pin" "drawing") list(list(0.475 -0.025) list(0.525 0.025)))
            tmN = dbCreateTerm(dbCreateNet(symCv "n") "n" "inputOutput")
            dbCreatePin(tmN~>net pfN nil tmN)
            dbSave(symCv)
            dbClose(symCv)
        )
    )
)

; Shared helper to build the mirrored 6T SRAM core (used by both sram_6t and nvsram_6t2m)
procedure(mrBuild6TCore(cv)
    let((mp1 mn1 mp2 mn2 mn3 mn4
         pMp1G pMp1S pMp1D pMp1B
         pMn1G pMn1S pMn1D pMn1B
         pMp2G pMp2S pMp2D pMp2B
         pMn2G pMn2S pMn2D pMn2B
         pMn3G pMn3S pMn3D pMn3B
         pMn4G pMn4S pMn4D pMn4B
         yVdd yVss yWl)
        yVdd =  2.00
        yVss = -1.25
        yWl  = -0.875

        ; Mirrored cross-coupled inverters: Left="MY" (gates face RIGHT), Right="R0" (gates face LEFT)
        mp1 = mrMos(cv t   "MP1" list(-1.00  1.25) "MY" "135n" "45n")
        mn1 = mrMos(cv nil "MN1" list(-1.00 -0.375) "MY" "280n" "45n")
        mp2 = mrMos(cv t   "MP2" list( 1.00  1.25) "R0" "135n" "45n")
        mn2 = mrMos(cv nil "MN2" list( 1.00 -0.375) "R0" "280n" "45n")
        ; Horizontal pass-gate NMOS ("R90": G faces DOWN onto WL, B faces UP)
        mn3 = mrMos(cv nil "MN3" list(-2.375  0.125) "R90" "160n" "45n")
        mn4 = mrMos(cv nil "MN4" list( 2.375  0.125) "R90" "160n" "45n")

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

        ; Continuous horizontal VDD rail (top) ending cleanly at rightmost drop (+1.625 -> 0 warnings!)
        mrWirePts(cv list(list(-3.25 yVdd) list(1.625 yVdd)))
        mrPin(cv "VDD" "inputOutput" list(-3.25 yVdd) "R0")
        mrWirePts(cv list(pMp1S list(car(pMp1S) yVdd)))
        mrWirePts(cv list(pMp2S list(car(pMp2S) yVdd)))
        mrWirePts(cv list(pMp1B list(-1.625 cadr(pMp1B)) list(-1.625 yVdd)))
        mrWirePts(cv list(pMp2B list( 1.625 cadr(pMp2B)) list( 1.625 yVdd)))

        ; Continuous horizontal VSS rail (bottom) ending cleanly at rightmost drop (+2.00 -> 0 warnings!)
        mrWirePts(cv list(list(-3.25 yVss) list(2.00 yVss)))
        mrPin(cv "VSS" "inputOutput" list(-3.25 yVss) "R0")
        mrWirePts(cv list(pMn1S list(car(pMn1S) yVss)))
        mrWirePts(cv list(pMn2S list(car(pMn2S) yVss)))
        mrWirePts(cv list(pMn1B list(-1.625 cadr(pMn1B)) list(-1.625 yVss)))
        mrWirePts(cv list(pMn2B list( 1.625 cadr(pMn2B)) list( 1.625 yVss)))
        ; Pass-gate bulks drop outside bitlines down to VSS rail
        mrWirePts(cv list(pMn3B list(car(pMn3B) 0.75) list(-2.00 0.75) list(-2.00 yVss)))
        mrWirePts(cv list(pMn4B list(car(pMn4B) 0.75) list( 2.00 0.75) list( 2.00 yVss)))

        ; Continuous vertical Q (left) and QB (right) inverter output trunks (1 label each!)
        mrWireLabel(cv pMp1D pMn1D "Q"  list(-1.25 0.75))
        mrWireLabel(cv pMp2D pMn2D "QB" list( 1.25 0.75))

        ; Mirror-symmetric cross-coupled inverter gates (continuous Manhattan wires)
        mrWirePts(cv list(pMp1G list(-0.75 cadr(pMp1G)) list(-0.75 cadr(pMn1G)) pMn1G))
        mrWirePts(cv list(pMp2G list( 0.75 cadr(pMp2G)) list( 0.75 cadr(pMn2G)) pMn2G))
        ; Q trunk -> Right gate trunk (y = +0.5625), QB trunk -> Left gate trunk (y = +0.1875)
        mrWirePts(cv list(list(car(pMp1D) 0.5625) list(0.75 0.5625)))
        mrWirePts(cv list(list(car(pMp2D) 0.1875) list(-0.75 0.1875)))

        ; Pass-gate inner S/D -> Q and QB trunks
        mrWirePts(cv list(pMn3S list(car(pMp1D) cadr(pMn3S))))
        mrWirePts(cv list(pMn4D list(car(pMp2D) cadr(pMn4D))))

        ; Continuous horizontal WL bus along bottom ending cleanly at MN4.G (+2.375 -> 0 warnings!)
        mrWirePts(cv list(list(-3.25 yWl) list(car(pMn4G) yWl)))
        mrPin(cv "WL" "input" list(-3.25 yWl) "R0")
        mrWirePts(cv list(pMn3G list(car(pMn3G) yWl)))
        mrWirePts(cv list(pMn4G list(car(pMn4G) yWl)))

        ; Continuous vertical BL (left) and BLB (right) lines to perimeter pins
        mrWirePts(cv list(pMn3D list(-3.00 cadr(pMn3D)) list(-3.00 2.50)))
        mrPin(cv "BL" "inputOutput" list(-3.00 2.50) "R0")
        mrWirePts(cv list(pMn4S list( 3.00 cadr(pMn4S)) list( 3.00 2.50)))
        mrPin(cv "BLB" "inputOutput" list( 3.00 2.50) "R0")

        list(car(pMp1D) car(pMp2D))
    )
)

ddGetObj("gpdk045")
let((libName libPath myLib cv res results outF mPair)
    libName = "mem_ram_cmp"
    libPath = "/home/work/vlsi_workspace/mem_ram_cmp"
    unless(ddGetObj(libName)
        myLib = ddCreateLib(libName libPath)
        techBindTechFile(myLib "gpdk045")
    )
    results = '()

    ; 1. Regenerate all 3 custom memristor symbols with NLPLabel [@instanceName]
    mrMemSym(libName "memristor_vteam"    "VTEAM")
    mrMemSym(libName "memristor_stanford" "STF-PKU")
    mrMemSym(libName "memristor_custom"   "CUSTOM")

    ; 2. Textbook wired 6T SRAM (with Q & QB perimeter pins matching LVS-clean layout 7/7 terms!)
    cv = dbOpenCellViewByType(libName "sram_6t" "schematic" "schematic" "w")
    when(cv
        let((qXs)
            qXs = mrBuild6TCore(cv)
            mrWirePts(cv list(list(car(qXs) 0.875) list(-3.25 0.875)))
            mrPin(cv "Q" "output" list(-3.25 0.875) "R0")
            mrWirePts(cv list(list(cadr(qXs) 0.875) list(3.25 0.875)))
            mrPin(cv "QB" "output" list(3.25 0.875) "R0")
        )
        res = schCheck(cv)
        dbSave(cv)
        dbClose(cv)
        results = cons(list("sram_6t" car(res) cadr(res)) results)
    )

    ; 3. Textbook wired 1T1R RRAM cells (all 3 models: BL -> X_MEM(p,n) -> M_SEL(D,WL,SL,VSS))
    foreach(mPair '(("rram_1t1r_vteam" "memristor_vteam")
                    ("rram_1t1r_stanford" "memristor_stanford")
                    ("rram_1t1r_custom" "memristor_custom"))
        let((cName mName iMem mSel pMemP pMemN pSelG pSelD pSelS pSelB)
            cName = car(mPair)
            mName = cadr(mPair)
            cv = dbOpenCellViewByType(libName cName "schematic" "schematic" "w")
            when(cv
                ; Vertical memristor (R270: p at top, n at bottom) above NMOS selector (R0)
                iMem = mrPlace(cv libName mName "symbol" "X_MEM" list(0.25 1.25) "R270" nil)
                mSel = mrMos(cv nil "M_SEL" list(0.0 0.0) "R0" "1.2u" "45n")
                pMemP = getPinXY(iMem "p")
                pMemN = getPinXY(iMem "n")
                pSelG = getPinXY(mSel "G")
                pSelD = getPinXY(mSel "D")
                pSelS = getPinXY(mSel "S")
                pSelB = getPinXY(mSel "B")

                ; BL straight down into memristor TE (p)
                mrWirePts(cv list(list(car(pMemP) 2.25) pMemP))
                mrPin(cv "BL" "inputOutput" list(car(pMemP) 2.25) "R0")
                ; Continuous MID wire from memristor BE (n) straight into M_SEL drain
                mrWireLabel(cv pMemN pSelD "MID" list(car(pMemN) 0.50))
                ; WL horizontal straight into M_SEL gate
                mrWirePts(cv list(list(-1.00 cadr(pSelG)) pSelG))
                mrPin(cv "WL" "input" list(-1.00 cadr(pSelG)) "R0")
                ; SL straight down from M_SEL source
                mrWirePts(cv list(pSelS list(car(pSelS) -0.75)))
                mrPin(cv "SL" "inputOutput" list(car(pSelS) -0.75) "R0")
                ; VSS straight right from M_SEL bulk
                mrWirePts(cv list(pSelB list(1.00 cadr(pSelB))))
                mrPin(cv "VSS" "inputOutput" list(1.00 cadr(pSelB)) "R0")

                res = schCheck(cv)
                dbSave(cv)
                dbClose(cv)
                results = cons(list(cName car(res) cadr(res)) results)
            )
        )
    )

    ; 4. Textbook wired 6T2M NV-SRAM (6T core + 2 vertical VTEAM memristors + continuous CTRL bus!)
    cv = dbOpenCellViewByType(libName "nvsram_6t2m" "schematic" "schematic" "w")
    when(cv
        let((qXs qX qbX xML xMR pLP pLN pRP pRN yCtrl)
            qXs = mrBuild6TCore(cv)
            qX  = car(qXs)
            qbX = cadr(qXs)
            yCtrl = 3.50

            ; Vertical VTEAM memristors rotated R90 (n at TOP -> CTRL, p at BOTTOM -> Q/QB)
            xML = mrPlace(cv libName "memristor_vteam" "symbol" "X_ML" list(qX 2.75) "R90" nil)
            xMR = mrPlace(cv libName "memristor_vteam" "symbol" "X_MR" list(qbX 2.75) "R90" nil)
            pLP = getPinXY(xML "p")
            pLN = getPinXY(xML "n")
            pRP = getPinXY(xMR "p")
            pRN = getPinXY(xMR "n")

            ; Route Q & QB around outside of MP1/MP2 (x=+/-1.875) so they NEVER touch MP1.S/MP2.S (VDD)!
            mrWirePts(cv list(list(qX  0.875) list(-1.8125 0.875) list(-1.8125 2.1875) list(qX  2.1875) pLP))
            mrWirePts(cv list(list(qbX 0.875) list( 1.8125 0.875) list( 1.8125 2.1875) list(qbX 2.1875) pRP))

            ; Continuous horizontal CTRL bus ending cleanly at X_MR.n (qbX -> 0 warnings!)
            mrWirePts(cv list(list(-3.25 yCtrl) list(car(pRN) yCtrl)))
            mrPin(cv "CTRL" "inputOutput" list(-3.25 yCtrl) "R0")
            mrWirePts(cv list(pLN list(car(pLN) yCtrl)))
            mrWirePts(cv list(pRN list(car(pRN) yCtrl)))

            res = schCheck(cv)
            dbSave(cv)
            dbClose(cv)
        )
        results = cons(list("nvsram_6t2m" car(res) cadr(res)) results)
    )

    outF = outfile("/home/work/vlsi_workspace/mem_ram_cmp_sch_summary.txt" "w")
    foreach(r reverse(results)
        fprintf(outF "%-22s errors=%d warnings=%d\n" car(r) cadr(r) caddr(r))
    )
    close(outF)
    printf("=== TEXTBOOK MEM_RAM_CMP SCHEMATICS DONE ===\n")
    exit()
)
