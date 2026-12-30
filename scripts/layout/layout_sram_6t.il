; layout_sram_6t.il - Mirror-symmetric compact 6T SRAM bitcell in gpdk045
; Sizing: PD(MN1/MN2)=280n/45n, PG(MN3/MN4)=160n/45n (CR=1.75), PU(MP1/MP2)=135n/45n (PR=0.844)
; Remember: gpdk045 Diva EXT reads labels on ("MetalX" "drawing")!
; Zero inline ; comments!

procedure(srRect(cv lyr purp x1 y1 x2 y2)
    dbCreateRect(cv list(lyr purp) list(list(x1 y1) list(x2 y2)))
)
procedure(srLabel(cv lyr purp xy txt h)
    dbCreateLabel(cv list(lyr purp) xy txt "centerCenter" "R0" "stick" h)
)
procedure(srPin(cv lyr netName dir x1 y1 x2 y2)
    let((net term rect)
        rect = srRect(cv lyr "pin" x1 y1 x2 y2)
        srLabel(cv lyr "drawing" list(0.5*(x1+x2) 0.5*(y1+y2)) netName 0.06)
        net = dbFindNetByName(cv netName)
        unless(net net = dbCreateNet(cv netName))
        term = dbFindTermByName(cv netName)
        unless(term term = dbCreateTerm(net netName dir))
        dbCreatePin(net rect nil term)
        rect
    )
)
procedure(srCont(cv x y) srRect(cv "Cont" "drawing" x-0.03 y-0.03 x+0.03 y+0.03))
procedure(srVia1(cv x y)
    srRect(cv "Via1" "drawing" x-0.035 y-0.035 x+0.035 y+0.035)
    srRect(cv "Metal1" "drawing" x-0.08 y-0.08 x+0.08 y+0.08)
    srRect(cv "Metal2" "drawing" x-0.08 y-0.08 x+0.08 y+0.08)
)
procedure(srVia2(cv x y)
    srRect(cv "Via2" "drawing" x-0.035 y-0.035 x+0.035 y+0.035)
    srRect(cv "Metal2" "drawing" x-0.08 y-0.08 x+0.08 y+0.08)
    srRect(cv "Metal3" "drawing" x-0.08 y-0.08 x+0.08 y+0.08)
)
procedure(srVia12(cv x y) srVia1(cv x y) srVia2(cv x y))
procedure(srVLine(cv lyr x y1 y2 w) srRect(cv lyr "drawing" x-0.5*w min(y1 y2) x+0.5*w max(y1 y2)))
procedure(srHLine(cv lyr y x1 x2 w) srRect(cv lyr "drawing" min(x1 x2) y-0.5*w max(x1 x2) y+0.5*w))
procedure(srContRowX(cv x1 x2 y)
    let((xc) xc = x1 while(xc <= x2 + 0.001 srCont(cv xc y) xc = xc + 0.18))
)

procedure(srMos1(cv x0 y0 wOx lPoly)
    let((sdW xEnd sx gx dx)
        sdW  = 0.30
        xEnd = x0 + 2*sdW + lPoly
        sx   = x0 + 0.5*sdW
        gx   = x0 + sdW + 0.5*lPoly
        dx   = x0 + sdW + lPoly + 0.5*sdW
        srRect(cv "Oxide" "drawing" x0 y0 xEnd y0+wOx)
        srRect(cv "Poly"  "drawing" x0+sdW y0-0.12 x0+sdW+lPoly y0+wOx+0.12)
        srVLine(cv "Metal1" sx y0+0.02 y0+wOx-0.02 0.08)
        srVLine(cv "Metal1" dx y0+0.02 y0+wOx-0.02 0.08)
        srCont(cv sx y0+0.5*wOx)
        srCont(cv dx y0+0.5*wOx)
        list(gx sx dx xEnd)
    )
)

ddGetObj("gpdk045")
let((cv xMax ySub yVss yWl yN yQ yQb yP yVdd mn3 mn1 mn2 mn4 mp1 mp2)
    cv = dbOpenCellViewByType("mem_ram_cmp" "sram_6t" "layout" "maskLayout" "w")

    xMax =  2.15
    yWl  = -1.05
    ySub = -0.56
    yVss = -0.24
    yN   =  0.22
    yQ   =  0.88
    yQb  =  1.24
    yP   =  1.66
    yVdd =  2.26

    ; NMOS row (lower): MN3(PG-L), MN1(PD-L) | MN2(PD-R), MN4(PG-R)
    ; Width of each MOS = 0.645u
    mn3 = srMos1(cv -1.90 yN 0.160 0.045)
    mn1 = srMos1(cv -0.98 yN 0.280 0.045)
    mn2 = srMos1(cv  0.335 yN 0.280 0.045)
    mn4 = srMos1(cv  1.255 yN 0.160 0.045)
    srRect(cv "Nimp" "drawing" -2.02 yN-0.12 2.02 yN+0.40)

    ; PMOS row (upper): MP1(PU-L) | MP2(PU-R)
    mp1 = srMos1(cv -0.98 yP 0.135 0.045)
    mp2 = srMos1(cv  0.335 yP 0.135 0.045)
    srRect(cv "Pimp"  "drawing" -1.12 yP-0.12 1.12 yP+0.26)
    srRect(cv "Nwell" "drawing" -xMax yP-0.28 xMax yVdd+0.28)

    ; P-sub tap + VSS rail (Metal1) tied together cleanly
    srRect(cv "Oxide" "drawing" -xMax+0.20 ySub-0.08 xMax-0.20 ySub+0.08)
    srRect(cv "Pimp"  "drawing" -xMax+0.10 ySub-0.16 xMax-0.10 ySub+0.16)
    srContRowX(cv -xMax+0.35 xMax-0.35 ySub)
    srHLine(cv "Metal1" ySub -xMax xMax 0.16)
    srVLine(cv "Metal1" -1.95 ySub yVss 0.10)
    srVLine(cv "Metal1"  1.95 ySub yVss 0.10)
    srHLine(cv "Metal1" yVss -xMax xMax 0.14)
    srPin(cv "Metal1" "VSS" "inputOutput" xMax-0.35 yVss-0.07 xMax yVss+0.07)

    ; MN1.S & MN2.S -> VSS
    srVLine(cv "Metal1" nth(1 mn1) yVss yN+0.10 0.08)
    srVLine(cv "Metal1" nth(1 mn2) yVss yN+0.10 0.08)

    ; N-well tap + VDD rail (Metal1)
    srRect(cv "Oxide" "drawing" -xMax+0.20 yVdd-0.08 xMax-0.20 yVdd+0.08)
    srRect(cv "Nimp"  "drawing" -xMax+0.10 yVdd-0.16 xMax-0.10 yVdd+0.16)
    srContRowX(cv -xMax+0.35 xMax-0.35 yVdd)
    srHLine(cv "Metal1" yVdd -xMax xMax 0.16)
    srPin(cv "Metal1" "VDD" "inputOutput" xMax-0.35 yVdd-0.08 xMax yVdd+0.08)

    ; MP1.S & MP2.S -> VDD (start at yP+0.00 for >= 0.03u M1 Cont enclosure!)
    srVLine(cv "Metal1" nth(1 mp1) yP+0.00 yVdd 0.08)
    srVLine(cv "Metal1" nth(1 mp2) yP+0.00 yVdd 0.08)

    ; Shared poly gates (exact 0.045u width at Oxide edge -> 0 POLY.SE.1/2 errors!)
    srRect(cv "Poly" "drawing" nth(0 mn1)-0.0225 yN+0.28 nth(0 mp1)+0.0225 yP)
    srRect(cv "Poly" "drawing" nth(0 mn2)-0.0225 yN+0.28 nth(0 mp2)+0.0225 yP)
    srRect(cv "Poly" "drawing" nth(0 mn1)-0.06 yQb-0.06 nth(0 mn1)+0.06 yQb+0.06)
    srRect(cv "Poly" "drawing" nth(0 mn2)-0.06 yQ-0.06  nth(0 mn2)+0.06 yQ+0.06)

    ; Q internal node (Metal2 horizontal at yQ): connects MP1.D, MN1.D, MN3.S, MP2.G/MN2.G
    srHLine(cv "Metal2" yQ -1.55 nth(0 mn2)+0.10 0.12)
    srPin(cv "Metal2" "Q" "output" -xMax yQ-0.06 -xMax+0.62 yQ+0.06)
    srHLine(cv "Metal2" yQ -xMax -1.55 0.12)
    ; MN3.S -> Q
    srVia1(cv nth(1 mn3) yN+0.08)
    srVLine(cv "Metal2" nth(1 mn3) yN+0.08 yQ 0.09)
    ; MN1.D -> Q
    srVia1(cv nth(2 mn1) yN+0.14)
    srVLine(cv "Metal2" nth(2 mn1) yN+0.14 yQ 0.09)
    ; MP1.D -> Q (M3 hop over yQb!)
    srVia12(cv nth(2 mp1) yP+0.07)
    srVLine(cv "Metal3" nth(2 mp1) yQ yP+0.07 0.09)
    srVia2(cv nth(2 mp1) yQ)
    ; Right gate (MN2.G/MP2.G) -> Q
    srCont(cv nth(0 mn2) yQ)
    srVia1(cv nth(0 mn2) yQ)

    ; QB internal node (Metal2 horizontal at yQb): connects MP2.D, MN2.D, MN4.S, MP1.G/MN1.G
    srHLine(cv "Metal2" yQb nth(0 mn1)-0.10 xMax 0.12)
    srPin(cv "Metal2" "QB" "output" xMax-0.38 yQb-0.06 xMax yQb+0.06)
    ; MN4.S -> QB (M3 hop over yQ!)
    srVia12(cv nth(1 mn4) yN+0.08)
    srVLine(cv "Metal3" nth(1 mn4) yN+0.08 yQb 0.09)
    srVia2(cv nth(1 mn4) yQb)
    ; MN2.D -> QB (M3 hop over yQ!)
    srVia12(cv nth(2 mn2) yN+0.14)
    srVLine(cv "Metal3" nth(2 mn2) yN+0.14 yQb 0.09)
    srVia2(cv nth(2 mn2) yQb)
    ; MP2.D -> QB
    srVia1(cv nth(2 mp2) yP+0.07)
    srVLine(cv "Metal2" nth(2 mp2) yQb yP+0.07 0.09)
    ; Left gate (MN1.G/MP1.G) -> QB
    srCont(cv nth(0 mn1) yQb)
    srVia1(cv nth(0 mn1) yQb)

    ; Wordline (Metal2 at yWl) -> MN3.G & MN4.G via Metal3 vertical drops (clear of VSS/P-sub!)
    srHLine(cv "Metal2" yWl -xMax xMax 0.12)
    srPin(cv "Metal2" "WL" "input" xMax-0.38 yWl-0.06 xMax yWl+0.06)
    srRect(cv "Poly" "drawing" nth(0 mn3)-0.18 yN-0.24 nth(0 mn3)+0.0225 yN-0.12)
    srCont(cv nth(0 mn3)-0.12 yN-0.18)
    srVia12(cv nth(0 mn3)-0.12 yN-0.18)
    srVLine(cv "Metal3" nth(0 mn3)-0.12 yWl yN-0.18 0.09)
    srVia2(cv nth(0 mn3)-0.12 yWl)

    srRect(cv "Poly" "drawing" nth(0 mn4)-0.0225 yN-0.24 nth(0 mn4)+0.18 yN-0.12)
    srCont(cv nth(0 mn4)+0.12 yN-0.18)
    srVia12(cv nth(0 mn4)+0.12 yN-0.18)
    srVLine(cv "Metal3" nth(0 mn4)+0.12 yWl yN-0.18 0.09)
    srVia2(cv nth(0 mn4)+0.12 yWl)

    ; Bitlines BL (left, MN3.D) & BLB (right, MN4.D) on Metal3 vertical (UP only, clear of WL!)
    srVia12(cv nth(2 mn3) yN+0.08)
    srVLine(cv "Metal3" nth(2 mn3) yN+0.02 yVdd+0.25 0.10)
    srVia2(cv nth(2 mn3) yVdd+0.20)
    srPin(cv "Metal2" "BL" "inputOutput" nth(2 mn3)-0.10 yVdd+0.12 nth(2 mn3)+0.10 yVdd+0.28)

    srVia12(cv nth(2 mn4) yN+0.08)
    srVLine(cv "Metal3" nth(2 mn4) yN+0.02 yVdd+0.25 0.10)
    srVia2(cv nth(2 mn4) yVdd+0.20)
    srPin(cv "Metal2" "BLB" "inputOutput" nth(2 mn4)-0.10 yVdd+0.12 nth(2 mn4)+0.10 yVdd+0.28)

    printf("=== SRAM_6T BBOX = %L ===\n" cv~>bBox)
    dbSave(cv)
    dbClose(cv)
    exit()
)
