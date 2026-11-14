; The "가" / "A" box, shared by main.ahk (at the caret) and cursor.ahk (by the mouse cursor). Needs util.ahk.

HANGUL_COLOR := "2A5CC8"  ; RGB hex
ENGLISH_COLOR := "4A4A4A"
TEXT_COLOR := "E6E6E6"
MODE_PROP := "ime.mode"   ; property of main.ahk's window holding the mode for cursor.ahk: 2 Hangul, 1 English

; A box with a label, hidden until shown.
ImeTip() {
    g := ClickThroughGui(ENGLISH_COLOR)
    g.SetFont("s9 bold c" TEXT_COLOR, "Segoe UI")
    return {gui: g, label: g.AddText("x0 y0 w20 h18 Center 0x200", ""), hangul: -1, shown: false}  ; 0x200: vertically centered
}

; Moving a shown box takes SetWindowPos alone, cheaper than Gui.Show; this runs on every cursor move.
ShowTip(tip, hangul, x, y) {
    if tip.hangul != hangul {
        tip.hangul := hangul
        tip.gui.BackColor := hangul ? HANGUL_COLOR : ENGLISH_COLOR
        tip.label.Text := hangul ? "가" : "A"
    }
    if tip.shown
        DllCall("SetWindowPos", "ptr", tip.gui.Hwnd, "ptr", 0, "int", x, "int", y, "int", 0, "int", 0, "uint", 0x0415)  ; NOSIZE|NOZORDER|NOACTIVATE|NOSENDCHANGING
    else
        tip.gui.Show("NA x" x " y" y " w20 h18"), tip.shown := true
}

HideTip(tip) => (tip.gui.Hide(), tip.shown := false)
