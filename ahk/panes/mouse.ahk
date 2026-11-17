; Right-button controls. The script takes the right button over: a short press is passed on as a
; right-click, a drag that ends outside the window it began on drops that window there (DropPane),
; previewed while dragging, and any other drag runs a gesture (GESTURES). Buttons pressed while it is
; held run their WHILE_RIGHT_HELD action instead of their own. Over a game the right button is left
; alone, so the game gets a real press and release.
;
; The hook decides each button event as it comes, but hotkey threads can start late: behind a Critical
; thread such as Update, a press's thread may only run once the button is already up. So what the hook
; decides by is recorded where it decides, in the press's HotIf (TakeRight), and the threads only do the
; work.

right := {taken: false, used: false, ctrl: false, x: 0, y: 0, hwnd: 0}  ; the last right press

StartMouse() {
    HotIf(TakeRight)
    Hotkey("*RButton", OnRightDown)
    HotIf((*) => right.taken)  ; the release goes where the press went
    Hotkey("*RButton Up", OnRightUp)
    HotIf((*) => RightHeld())
    for key, action in WHILE_RIGHT_HELD
        Hotkey("*" key, RunWhileRightHeld.Bind(action))
    HotIf()
}

; Whether the script takes a right press; if so, where it went down, recorded as the hook sees it.
TakeRight(*) {
    if right.taken := !IsOverGame() {
        MouseGetPos(&x, &y, &hwnd)
        right.used := false, right.x := x, right.y := y, right.hwnd := hwnd
    }
    return right.taken
}

; Whether Right is down on a press the script took.
RightHeld() => right.taken && GetKeyState("RButton", "P")

; Whether the window under the cursor is a game, by the games Windows has seen run (Game Bar's
; GameConfigStore), windowed or fullscreen. Looked up once per window.
IsOverGame() {
    static games := Map()  ; hwnd -> whether it is a game
    MouseGetPos(, , &hwnd)
    if !games.Has(hwnd) {
        paths := Map(), paths.CaseSense := false
        loop reg GAME_STORE_KEY, "K"
            paths[RegRead(A_LoopRegKey "\" A_LoopRegName, "MatchedExeFullPath", "")] := true
        try games[hwnd] := paths.Has(WinGetProcessPath(hwnd))
        catch
            games[hwnd] := false
    }
    return games[hwnd]
}

OnRightDown(*) => SetTimer(PreviewDrop, POLL_MS)

RunWhileRightHeld(action, *) {
    right.used := true  ; the release is then neither a right-click, a drop nor a gesture
    SetTimer(PreviewDrop, 0), ShowMoves()
    action()
}

; Critical, so the release (OnRightUp) never lands between working out a preview and showing it.
PreviewDrop() {
    Critical
    MouseGetPos(&x, &y)
    try {
        if ReleaseKind(x, y) = "drop" && (base := CurrentLayout(), p := DropPane(base, right.hwnd, x, y))
            return ShowMoves(Preview(base, (l) => Put(l, right.hwnd, p), right.hwnd))
    }
    ShowMoves()
}

OnRightUp(*) {
    if right.ctrl  ; held down by WheelTab
        right.ctrl := false, Send("{Ctrl up}")
    ; A selection still going had Right released first, which cancels it; but Left going up in the
    ; meantime, the two let go of together, still puts the window.
    EndSelection(!GetKeyState("LButton", "P"))
    if right.used
        return
    SetTimer(PreviewDrop, 0), ShowMoves()
    MouseGetPos(&x, &y)
    switch ReleaseKind(x, y) {
        case "click": Send("{RButton}")
        case "drop": Drop(right.hwnd, x, y)
        default: RunGesture(right.hwnd, x - right.x, y - right.y)
    }
}

Drop(hwnd, x, y) {
    if p := DropPane(CurrentLayout(), hwnd, x, y)
        Update((l) => Put(l, hwnd, p), hwnd)
}

; Where dropping the window at the point puts it: in the pane of the window on the grid there, which then
; makes room, usually by swapping; in the cell there over the desktop or a window off the grid; "" over
; anything else.
DropPane(l, hwnd, x, y) {
    under := WindowAt(x, y)
    if under = hwnd
        return ""
    if (w := l.wins.Get(under, "")) && InPlay(w) && Current(w)
        return Current(w)
    return IsDesktop(under) || IsAppWindow(under) ? CellAt(GridAt(l.grids, x, y), x, y) : ""
}

; What releasing Right at the point does: a "click" when it barely moved, a "drop" outside the app
; window it went down on, else a "gesture".
ReleaseKind(x, y) {
    if Max(Abs(x - right.x), Abs(y - right.y)) < GESTURE_PX
        return "click"
    try {
        if IsAppWindow(right.hwnd) && !InRect(FrameRect(right.hwnd), x, y)
            return "drop"
    }
    return "gesture"
}

RunGesture(hwnd, dx, dy) {
    if !IsAppWindow(hwnd) || !(action := GESTURES.Get(GestureDir(dx, dy), ""))
        return
    try {
        if action is String
            WinActivate(hwnd), WinWaitActive(hwnd, , 1) && Send(action)  ; never send to another window
        else
            action(hwnd)
    }
}

; Nearest of 8 compass directions for a drag; screen y grows downward, so north is dy < 0.
GestureDir(dx, dy) {
    static names := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
    angle := DllCall("msvcrt\atan2", "double", dy, "double", dx, "double")
    return names[Mod(Round(angle / ATan(1)) + 8, 8) + 1]  ; ATan(1): 45 degrees
}

; Keeps Ctrl down until Right is released, like holding Ctrl and pressing Tab on the keyboard,
; so apps with a recent-tabs switcher (Ctrl+Tab picks on Ctrl release) keep moving through it.
; The window under the cursor is activated first, so the wheel switches tabs where it points.
WheelTab(keys) {
    if !GetKeyState("Ctrl") {
        MouseGetPos(, , &hwnd)
        try WinActivate(hwnd)
        Send("{Ctrl down}"), right.ctrl := true
    }
    Send("{Blind}" keys)  ; Blind: keep the held Ctrl
}
