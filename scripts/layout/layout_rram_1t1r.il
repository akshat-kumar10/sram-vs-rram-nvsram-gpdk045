; layout_rram_1t1r.il - Compact 1T1R RRAM cell layout in gpdk045
; 1T NMOS selector (400n/45n) + BEOL Top-Metal (Metal3) memristor contact pad stacked over drain!
; Zero extra silicon footprint for the BEOL HfOx memristor element.
; Remember: gpdk045 Diva EXT reads labels on ("MetalX" "drawing")!

procedure(rrRect(cv lyr purp x1 y1 x2 y2)
    dbCreateRect(cv list(lyr purp) list(list(x1 y1) list(x2 y2)))
)
procedure(rrLabel(cv lyr purp xy txt h)
    dbCreateLabel(cv list(lyr purp) xy txt "centerCenter" "R0" "stick" h)
)
procedure(rrPin(cv lyr netName dir x1 y1 x2 y2)
    let((net term rect)
        rect = rrRect(cv lyr "pin" x1 y1 x2 y2)
        rrLabel(cv lyr "drawing" list(0.5*(x1+x2) 0.5*(y1+y2)) netName 0.06)
        net = dbFindNetByName(cv netName)
        unless(net net = dbCreateNet(cv netName))
        term = dbFindTermByName(cv netName)
        unless(term term = dbCreateTerm(net netName dir))
        dbCreatePin(net rect nil term)
        rect
    )
)
procedure(rrCont(cv x y) rrRect(cv "Cont" "drawing" x-0.03 y-0.03 x+0.03 y+0.03))
procedure(rrVia1(cv x y)
    rrRect(cv "Via1" "drawing" x-0.035 y-0.035 x+0.035 y+0.035)
    rrRect(cv "Metal1" "drawing" x-0.08 y-0.08 x+0.08 y+0.08)
    rrRect(cv "Metal2" "drawing" x-0.08 y-0.08 x+0.08 y+0.08)
)
procedure(rrVia2(cv x y)
    rrRect(cv "Via2" "drawing" x-0.035 y-0.035 x+0.035 y+0.035)
    rrRect(cv "Metal2" "drawing" x-0.08 y-0.08 x+0.08 y+0.08)
    rrRect(cv "Metal3" "drawing" x-0.08 y-0.08 x+0.08 y+0.08)
)
procedure(rrVLine(cv lyr x y1 y2 w) rrRect(cv lyr "drawing" x-0.5*w min(y1 y2) x+0.5*w max(y1 y2)))
procedure(rrHLine(cv lyr y x1 x2 w) rrRect(cv lyr "drawing" min(x1 x2) y-0.5*w max(x1 x2) y+0.5*w))

ddGetObj("gpdk045")
let((cv x0 y0 wOx lPoly sdW sx gx dx xEnd xMax ySl yVss yWl)
    cv = dbOpenCellViewByType("mem_ram_cmp" "rram_1t1r_cmos" "layout" "maskLayout" "w")

    x0    = -0.3225
    y0    =  0.22
    wOx   =  1.200
    lPoly =  0.045
    sdW   =  0.30
    xEnd  = x0 + 2*sdW + lPoly
    sx    = x0 + 0.5*sdW
    gx    = x0 + sdW + 0.5*lPoly
    dx    = x0 + sdW + lPoly + 0.5*sdW

    xMax =  0.65
    yVss = -0.35
    ySl  = -0.05
    yWl  =  1.66

    ; Selector NMOS M_SEL (1.2u/45n - matched to Spectre 1T1R RESET compliance!)
    rrRect(cv "Oxide" "drawing" x0 y0 xEnd y0+wOx)
    rrRect(cv "Nimp"  "drawing" x0-0.12 y0-0.12 xEnd+0.12 y0+wOx+0.12)
    rrRect(cv "Poly"  "drawing" x0+sdW y0-0.12 x0+sdW+lPoly y0+wOx+0.24)
    rrVLine(cv "Metal1" sx y0+0.02 y0+wOx-0.02 0.08)
    rrVLine(cv "Metal1" dx y0+0.02 y0+wOx-0.02 0.08)
    rrCont(cv sx y0+0.15)
    rrCont(cv sx y0+0.45)
    rrCont(cv sx y0+0.75)
    rrCont(cv sx y0+1.05)
    rrCont(cv dx y0+0.15)
    rrCont(cv dx y0+0.45)
    rrCont(cv dx y0+0.75)
    rrCont(cv dx y0+1.05)

    ; P-sub tap (VSS)
    rrRect(cv "Oxide" "drawing" -xMax+0.16 yVss-0.08 xMax-0.16 yVss+0.08)
    rrRect(cv "Pimp"  "drawing" -xMax+0.08 yVss-0.16 xMax-0.08 yVss+0.16)
    rrCont(cv -0.25 yVss)
    rrCont(cv  0.00 yVss)
    rrCont(cv  0.25 yVss)
    rrHLine(cv "Metal1" yVss -xMax xMax 0.14)
    rrPin(cv "Metal1" "VSS" "inputOutput" xMax-0.30 yVss-0.07 xMax yVss+0.07)

    ; Source line SL (Metal1 horizontal) -> M_SEL.S
    rrHLine(cv "Metal1" ySl -xMax xMax 0.12)
    rrVLine(cv "Metal1" sx ySl y0+0.10 0.08)
    rrPin(cv "Metal1" "SL" "inputOutput" xMax-0.30 ySl-0.06 xMax ySl+0.06)

    ; Wordline WL (Metal2 horizontal) -> M_SEL.G with full Poly contact landing pad
    rrRect(cv "Poly" "drawing" gx-0.06 y0+wOx+0.08 gx+0.06 y0+wOx+0.20)
    rrCont(cv gx y0+wOx+0.14)
    rrVia1(cv gx y0+wOx+0.14)
    rrHLine(cv "Metal2" yWl -xMax xMax 0.12)
    rrVLine(cv "Metal2" gx y0+wOx+0.14 yWl 0.09)
    rrPin(cv "Metal2" "WL" "input" -xMax yWl-0.06 -xMax+0.30 yWl+0.06)

    ; Drain -> Stacked BEOL Memristor Contact Pad (M1->Via1->M2->Via2->M3 0.30x0.30u pad!)
    rrVia1(cv dx y0+0.60)
    rrVia2(cv dx y0+0.60)
    rrRect(cv "Metal3" "drawing" dx-0.15 y0+0.45 dx+0.15 y0+0.75)
    rrPin(cv "Metal3" "MID" "inputOutput" dx-0.15 y0+0.45 dx+0.15 y0+0.75)

    printf("=== RRAM_1T1R_CMOS BBOX = %L ===\n" cv~>bBox)
    dbSave(cv)
    dbClose(cv)
    exit()
)
