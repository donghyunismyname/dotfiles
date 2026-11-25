; Focus border: four click-through bars just outside the active window's visible frame,
; moved on window events instead of polling.

bordered := 0  ; the window the border is around

; A window can stop showing without another taking the focus (hidden to the tray, cloaked as a closed UWP
; app does), so its hiding, destruction and cloaking count too, not only focus changes.
StartBorder() {
    HookWinEvents([EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_MINIMIZESTART, EVENT_SYSTEM_MINIMIZEEND,
        EVENT_OBJECT_LOCATIONCHANGE, EVENT_OBJECT_HIDE, EVENT_OBJECT_DESTROY, EVENT_OBJECT_CLOAKED,
        EVENT_OBJECT_UNCLOAKED], OnBorderEvent)
    UpdateBorder()
}

; Object events come from every window (and the cursor); only the bordered and the active window's matter.
OnBorderEvent(event, hwnd, idObject) {
    if event < 0x8000 || idObject = OBJID_WINDOW && (hwnd = bordered || hwnd = DllCall("GetForegroundWindow", "ptr"))
        SetTimer(UpdateBorder, -1)
}

UpdateBorder() {
    global bordered
    static bars := [], last := ""
    if !bars.Length
        loop 4
            bars.Push(ClickThroughGui(BORDER_COLOR))
    r := "", bordered := 0
    try {
        hwnd := WinExist("A")
        if hwnd && IsAppWindow(hwnd) && WinGetMinMax(hwnd) != -1
            r := FrameRect(hwnd), bordered := hwnd
    }
    key := r ? r.x "," r.y "," r.w "," r.h : ""
    if key = last
        return
    last := key
    if !r {
        for g in bars
            g.Hide()
        return
    }
    t := BORDER_WIDTH, x := r.x - t, y := r.y - t, w := r.w + 2 * t, h := r.h + 2 * t
    for i, b in [[x, y, w, t], [x, y + h - t, w, t], [x, y, t, h], [x + w - t, y, t, h]]
        bars[i].Show("NA x" b[1] " y" b[2] " w" b[3] " h" b[4])
}
