ddGetObj("gpdk045")
let((outF pair cv tm fg bb cxy)
    outF = outfile("/home/work/vlsi_workspace/g45_pin_coords.txt" "w")
    foreach(pair '(("gpdk045" "nmos1v") ("gpdk045" "pmos1v"))
        cv = dbOpenCellViewByType(car(pair) cadr(pair) "symbol" "" "r")
        when(cv
            fprintf(outF "SYM %s/%s:\n" car(pair) cadr(pair))
            foreach(tm cv~>terminals
                fg = car(tm~>pins)~>fig
                when(fg
                    bb = fg~>bBox
                    cxy = list(0.5*(caar(bb)+caadr(bb)) 0.5*(cadar(bb)+cadadr(bb)))
                    fprintf(outF "  PIN %s = %L\n" tm~>name cxy)
                )
            )
            fprintf(outF "  BBOX = %L\n" cv~>bBox)
            dbClose(cv)
        )
    )
    close(outF)
    exit()
)
