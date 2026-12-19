#Requires AutoHotkey v2.0
#SingleInstance Force
#Include %A_LineFile%\..\..\lib\util.ahk
#Include %A_LineFile%\..\..\lib\winevent.ahk
#Include %A_LineFile%\..\..\lib\ime.ahk
#Include %A_LineFile%\..\caret.ahk
#Include %A_LineFile%\..\tip.ahk

; Input mode: a small "가" / "A" box just below the text caret shows it, and it is kept the same across
; windows (Windows keeps one per window). cursor.ahk shows it by the mouse cursor too, reading it from a
; property of this script's window (MODE_PROP).
; Kept apart from panes/main.ahk and cursor.ahk: its calls into other apps can block for a while, and AHK
; has one thread, so inside them they would stall the mouse hook or the box following the cursor.
; The box is updated on window events (caret moved, focus or foreground changed) and the 한/영 key.

; ---- Config ----
UPDATE_DELAY_MS := 30     ; after an event, so a burst of events causes one update
EMPTY_LINE_H := 24        ; px; an empty field has no text to measure a line by

; Work in physical pixels on every monitor, even with mixed display scaling.
DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")
A_IconTip := "ime"
ProcessSetPriority("High")  ; so the box keeps up with the caret while the CPU is busy
caretTip := ImeTip()
imeMode := -1  ; 1 Hangul, 0 English, -1 not seen yet
; Chromium's text inserted / removed events are left out: they come from any text that changes, such as
; a reply streaming into a chat app, while a caret moved by typing raises IA2_EVENT_TEXT_CARET_MOVED.
HookWinEvents([EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_MOVESIZEEND, EVENT_OBJECT_SHOW, EVENT_OBJECT_HIDE,
    EVENT_OBJECT_FOCUS, EVENT_OBJECT_LOCATIONCHANGE, EVENT_OBJECT_TEXTSELECTIONCHANGED,
    IA2_EVENT_TEXT_CARET_MOVED], OnImeEvent)
Hotkey("~vk15", (*) => SetTimer(UpdateImeTip, -UPDATE_DELAY_MS))  ; 한/영 key, also sent by keyboard/main.ahk
UpdateImeTip()

; Location changes come from every window and the cursor; only the caret's matter.
OnImeEvent(event, hwnd, idObject) {
    if event != EVENT_OBJECT_LOCATIONCHANGE || idObject = OBJID_CARET
        SetTimer(UpdateImeTip, -UPDATE_DELAY_MS)
}

UpdateImeTip() {
    static last := ""
    key := ""
    try {
        if c := FocusCaret()
            hangul := SyncHangul(c.focus), key := c.x "," c.y "," c.h "," hangul
    }
    if key = last
        return
    last := key
    if !key
        return HideTip(caretTip)
    ShowTip(caretTip, hangul, c.x, c.y + c.h + 2)
}

; One mode for all windows: a newly focused control takes the mode last used, and a change made in
; the focused control becomes the mode to keep. Returns the focused control's mode.
SyncHangul(focus) {
    global imeMode
    static lastFocus := 0
    hangul := IsHangul(focus)
    if focus != lastFocus && imeMode >= 0 && hangul != imeMode
        hangul := SetHangul(focus, imeMode)
    lastFocus := focus, imeMode := hangul
    DllCall("SetProp", "ptr", A_ScriptHwnd, "str", MODE_PROP, "ptr", hangul + 1)  ; for cursor.ahk
    return hangul
}
