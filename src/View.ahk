; GPM の窓の見せ方。開いて探している間は見えないようにしておき、使う人が選ぶときだけ、小さくして見せる。
; 最小化すると Chrome が画面を更新しなくなり、検索も読み取りもできないので、前面に置いたまま透明にする

class View {
    ; on: 透明にしている窓 / saved: 小さくする前の位置と大きさ / fitted: 小さくしたときの位置と大きさ
    ; onEscape: 透明にしている間に Esc が押されたときに呼ぶもの
    static on := 0, saved := 0, fitted := "", onEscape := 0

    ; 透明にする。見えない窓をクリックしてしまわないよう、クリックは後ろに通す
    static Conceal(gpm) {
        if !Cfg.hideWindow || this.on = gpm
            return
        ; 小さくしたあとで使う人が大きさを変えていたら、それを元の大きさとみなす
        if !this.saved || this.Rect(gpm) != this.fitted
            this.saved := this.Placement(gpm)
        this.on := gpm
        WinSetTransparent(0, gpm), WinSetExStyle("+0x20", gpm), this.Escape("On")
    }

    ; 見せる。near を渡すと、小さくしてその窓に重ねる
    static Show(gpm, near := 0) {
        if this.on != gpm
            return
        if near && WinExist(near)
            this.Fit(gpm, near)
        this.Clear(gpm)
        Log("shown")
    }

    ; 最小化して、見え方と大きさを元に戻す
    static PutAway(gpm) {
        WinMinimize(gpm)
        loop 25 {
            if WinGetMinMax(gpm) = -1
                break
            Sleep(20)
        }
        if this.on = gpm
            this.Clear(gpm)
        if this.saved && this.fitted != "" && this.Rect(gpm) = this.fitted {
            ; 最小化のまま、次に開くときの位置だけを戻す
            if NumGet(this.saved, 8, "uint") = 3
                NumPut("uint", 2, this.saved, 4)
            NumPut("uint", 7, this.saved, 8)
            DllCall("SetWindowPlacement", "ptr", gpm, "ptr", this.saved)
        }
        this.saved := 0, this.fitted := ""
    }

    ; 途中でやめるとき。見えないまま前面に残さない
    static Cancel() {
        gpm := this.on
        if !gpm
            return
        if !WinExist(gpm) {
            this.on := this.saved := 0, this.fitted := "", this.Escape("Off")
            return
        }
        front := WinActive(gpm)
        this.PutAway(gpm)
        if front
            FocusOrigin()
    }

    ; 前に動いていたものが途中で止まり、透明のまま残っていたら、見えるように戻す
    static Recover() {
        try if (gpm := FindGpm()) && WinGetTransparent(gpm) = 0
            this.Clear(gpm)
    }

    static Clear(gpm) {
        this.on := 0, this.Escape("Off")
        WinSetExStyle("-0x20", gpm), WinSetTransparent("Off", gpm)
    }

    ; Esc は、透明な窓が前面にある間だけ受け取る（Windows Hello の画面やほかのアプリの Esc は奪わない）
    static Escape(state) {
        static inFront := (*) => View.on && WinActive(View.on)
        if !this.onEscape
            return
        HotIf(inFront), Hotkey("Escape", this.onEscape, state), HotIf()
    }

    static Fit(gpm, near) {
        if WinGetMinMax(gpm) = 1
            WinRestore(gpm)
        k := A_ScreenDPI / 96
        WorkArea(near, &l, &t, &r, &b), WinGetPos(&x, &y, &w, &h, near)
        width := Min(Round(720 * k), r - l), height := Min(Round(620 * k), b - t)
        WinMove(Min(Max(x + (w - width) // 2, l), r - width), Min(Max(y + (h - height) // 2, t), b - height), width, height, gpm)
        this.fitted := this.Rect(gpm)
    }

    static Placement(gpm) {
        p := Buffer(44, 0), NumPut("uint", 44, p)
        DllCall("GetWindowPlacement", "ptr", gpm, "ptr", p)
        return p
    }

    static Rect(gpm) {
        p := this.Placement(gpm), text := ""
        loop 4
            text .= NumGet(p, 24 + 4 * A_Index, "int") " "
        return text
    }
}

HideGpm(gpm) {
    View.PutAway(gpm)
    if Cfg.afterCopy = "close"
        WinClose(gpm)
}

; その窓がある画面の、タスクバーを除いた範囲
WorkArea(hwnd, &l, &t, &r, &b) {
    try WinGetPos(&x, &y, &w, &h, hwnd)
    catch
        x := y := w := h := 0
    cx := x + w // 2, cy := y + h // 2
    MonitorGetWorkArea(, &l, &t, &r, &b)
    loop MonitorGetCount() {
        MonitorGetWorkArea(A_Index, &ml, &mt, &mr, &mb)
        if cx >= ml && cx < mr && cy >= mt && cy < mb
            l := ml, t := mt, r := mr, b := mb
    }
}
