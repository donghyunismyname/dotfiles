; What the user does to windows outside the script's own controls, turned into layout updates
; (model.ahk, sync.ahk): restoring, minimizing, closing, opening, and moving windows by other means. The script's
; own changes raise the same events; MarkOwn tells those apart for OWN_CHANGE_MS.

own := Map()  ; window -> A_TickCount when the script last changed it

MarkOwn(hwnd) => own[hwnd] := A_TickCount
IsOwn(hwnd) => A_TickCount - own.Get(hwnd, -OWN_CHANGE_MS) < OWN_CHANGE_MS

StartEvents() {
    HookWinEvents([EVENT_SYSTEM_MINIMIZEEND], (event, hwnd, idObject) => IsOwn(hwnd) || Soon(() => Update((l) => GoHome(l, hwnd))))
    HookWinEvents([EVENT_SYSTEM_MINIMIZESTART], (event, hwnd, idObject) => IsOwn(hwnd) || SettleSoon())
    ; Only a window that had claims frees cells; any other (a tooltip, the script's own previews) would
    ; just run a Critical Update for nothing.
    HookWinEvents([EVENT_OBJECT_DESTROY], (event, hwnd, idObject) => idObject = OBJID_WINDOW
        && (own.Has(hwnd) && own.Delete(hwnd), WasManaged(hwnd) && SettleSoon()))
    HookWinEvents([EVENT_OBJECT_HIDE], (event, hwnd, idObject) => idObject = OBJID_WINDOW && IsManaged(hwnd) && SettleSoon())
    ; Cloaked (a closed UWP app, another virtual desktop), a window is out of play like a hidden one, and
    ; uncloaked it comes back by its claims, not on top of whatever took its pane meanwhile.
    HookWinEvents([EVENT_OBJECT_CLOAKED, EVENT_OBJECT_UNCLOAKED], (event, hwnd, idObject) => idObject = OBJID_WINDOW
        && IsManaged(hwnd) && SettleSoon())
    HookWinEvents([EVENT_OBJECT_SHOW], (event, hwnd, idObject) => idObject = OBJID_WINDOW && IsTopLevel(hwnd)
        && SetTimer(Shown.Bind(hwnd), -NEW_WINDOW_DELAY_MS))
    HookWinEvents([EVENT_SYSTEM_MOVESIZEEND], (event, hwnd, idObject) => !IsOwn(hwnd) && Soon(LeaveGrid.Bind(hwnd)))
    HookWinEvents([EVENT_OBJECT_LOCATIONCHANGE], (event, hwnd, idObject) => idObject = OBJID_WINDOW && IsManaged(hwnd)
        && !IsOwn(hwnd) && SetTimer(CheckDrift, -DRIFT_CHECK_DELAY_MS))
    Settle()
}

Soon(fn) => SetTimer(fn, -1)
IsTopLevel(hwnd) => DllCall("GetAncestor", "ptr", hwnd, "uint", 1, "ptr") = DllCall("GetDesktopWindow", "ptr")  ; GA_PARENT

; Resolves without an action, e.g. after windows closed: those left go back where they can.
Settle() => Update((l) => "")

; Settles once a burst of closing or hiding windows is over.
SettleSoon() => SetTimer(Settle, -SETTLE_DELAY_MS)

; A window shown again (e.g. back from the tray) goes home; one shown for the first time joins the grid
; when it fills a pane (Adopt).
Shown(hwnd) {
    try {
        if IsOwn(hwnd) || !IsAppWindow(hwnd)
            return
        Update((l) => GoHome(l, hwnd))
    }
}

; Moved or resized by hand: the window leaves the grid, and what it held is free for the others; landing
; on a pane, it joins again there (Adopt).
LeaveGrid(hwnd) {
    ClearClaims(hwnd)
    Settle()
}

; A window on the grid moved by other means (Win+arrow keys, its own app) leaves it once off its pane;
; one only a few pixels off, e.g. restored with a guessed border width, is fitted back. A window larger
; than its pane from the right top-left corner is one its app keeps from shrinking, and is left so.
CheckDrift() {
    Critical
    for hwnd, w in LoadLayout().wins
        try {
            if w.minimized || w.maximized || IsOwn(hwnd) || !(p := Current(w))
                continue
            f := FrameRect(hwnd), r := PaneRect(p)
            if f.x = r.x && f.y = r.y && f.w = r.w && f.h = r.h || KeptLarger(f, r)
                continue
            if CloseTo(f, r)
                MarkOwn(hwnd), MoveTo(hwnd, r, false)
            else
                LeaveGrid(hwnd)
        }
}

KeptLarger(f, r) => Abs(f.x - r.x) <= MATCH_TOLERANCE && Abs(f.y - r.y) <= MATCH_TOLERANCE && f.w >= r.w && f.h >= r.h
