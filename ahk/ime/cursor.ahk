#Requires AutoHotkey v2.0
#SingleInstance Force
#Include %A_LineFile%\..\..\lib\util.ahk
#Include %A_LineFile%\..\tip.ahk

; Input mode by the mouse cursor: a "가" / "A" box that follows the cursor by polling, showing the mode
; main.ahk last saw at a caret. Kept apart from main.ahk, whose calls into other apps block it for up to
; ~150 ms at a time; inside it the box froze and then jumped after the cursor.

; ---- Config ----
POLL_MS := 15
TIP_DX := 16  ; px from the cursor's hotspot to the box, clear of the arrow
TIP_DY := 24

; Work in physical pixels on every monitor, even with mixed display scaling.
DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")
A_IconTip := "ime cursor"
ProcessSetPriority("High")  ; so the box keeps up with the cursor while the CPU is busy
DetectHiddenWindows(true), SetTitleMatchMode(2)
tip := ImeTip()
SetTimer(Follow, POLL_MS)

; Hidden while the cursor is (some apps hide it while typing) and until main.ahk has seen a mode.
Follow() {
    static last := "", ci := Buffer(24, 0)  ; CURSORINFO
    NumPut("uint", 24, ci)
    mode := SeenMode()
    shown := mode >= 0 && DllCall("GetCursorInfo", "ptr", ci) && NumGet(ci, 4, "uint") & 1  ; CURSOR_SHOWING
    x := NumGet(ci, 16, "int") + TIP_DX, y := NumGet(ci, 20, "int") + TIP_DY
    key := shown ? x "," y "," mode : ""
    if key = last
        return
    last := key
    if !shown
        return HideTip(tip)
    ShowTip(tip, mode, x, y)
}

; 1 Hangul, 0 English, -1 not seen yet or main.ahk not running.
SeenMode() {
    static main := 0
    if !DllCall("IsWindow", "ptr", main)
        main := WinExist("ime\main.ahk - AutoHotkey ahk_class AutoHotkey")
    return main ? DllCall("GetProp", "ptr", main, "str", MODE_PROP, "ptr") - 1 : -1
}
