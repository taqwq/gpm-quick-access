; 画面: 状態の表示、右下のアイコンのメニュー、使い方・設定・動作の確認の窓。

global UI_INK := "1D1D1B", UI_RED := "C8402A", UI_GREY := "6B6862"

UiFont() => Language() = "ja" ? "Yu Gothic UI" : "Segoe UI"

; ---------- 状態の表示 ----------

; 対象の窓のすぐ下に帯を出す。クリックは後ろに通し、前面の窓も変えない
class Strip {
    static gui := 0

    static Show(text, ms, hwnd := 0) {
        this.Hide()
        g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08080020 -DPIScale")
        WinSetTransparent(255, g)
        k := A_ScreenDPI / 96, px(n) => Round(n * k)
        g.BackColor := UI_INK, g.MarginX := 0, g.MarginY := 0
        g.SetFont("s11 cFFFFFF q5", UiFont())
        body := g.AddText("x" px(22) " y" px(12), text)
        body.GetPos(, , &w, &h)
        if w > px(620) {
            body.Visible := false
            body := g.AddText("x" px(22) " y" px(12) " w" px(620), text)
            body.GetPos(, , &w, &h)
        }
        ; 左の赤い線は、アイコンと同じ「入力欄のカーソル」
        g.AddText("x" px(10) " y" px(12) " w" px(3) " h" h " Background" UI_RED)
        w += px(22 + 18), h += px(24)
        this.Place(hwnd, w, h, px(8), &x, &y)
        g.Show("NA x" x " y" y " w" w " h" h)
        this.gui := g
        SetTimer(this.timer := () => this.Hide(), -ms)
    }

    static timer := 0
    static Hide() {
        if this.timer
            SetTimer(this.timer, 0), this.timer := 0
        if this.gui
            this.gui.Destroy(), this.gui := 0
    }

    ; 窓の下に収まらなければ、窓の中の下の端に重ねる
    static Place(hwnd, w, h, gap, &x, &y) {
        try WinGetPos(&wx, &wy, &ww, &wh, hwnd || "A")
        catch
            wx := 0, wy := 0, ww := A_ScreenWidth, wh := A_ScreenHeight
        cx := wx + ww // 2, cy := wy + wh // 2
        MonitorGetWorkArea(, &l, &t, &r, &b)
        loop MonitorGetCount() {
            MonitorGetWorkArea(A_Index, &ml, &mt, &mr, &mb)
            if cx >= ml && cx < mr && cy >= mt && cy < mb
                l := ml, t := mt, r := mr, b := mb
        }
        x := Min(Max(cx - w // 2, l + gap), r - w - gap)
        y := Min(wy + wh + gap, b - h - gap)
    }
}

Tip(text, ms, hwnd := 0) => Strip.Show(text, ms, hwnd)

ShortTitle(hwnd) {
    try title := WinGetTitle(hwnd)
    catch
        title := ""
    if title = ""
        try title := WinGetProcessName(hwnd)
    return StrLen(title) > 30 ? SubStr(title, 1, 30) "…" : title
}

; ---------- 右下のアイコン ----------

BuildTray() {
    A_IconTip := APP_NAME " " APP_VERSION "`n" Cfg.hotkeyLabel
    if !A_IsCompiled && FileExist(A_ScriptDir "\build\icon.ico")
        TraySetIcon(A_ScriptDir "\build\icon.ico")
    A_TrayMenu.Delete()
    A_TrayMenu.Add(Msg("menuOpen", Cfg.hotkeyLabel), (*) => Toggle())
    A_TrayMenu.Add(Msg("menuClear"), (*) => ClearNow())
    A_TrayMenu.Add()
    A_TrayMenu.Add(Msg("menuGuide"), (*) => ShowGuide())
    A_TrayMenu.Add(Msg("menuSettings"), (*) => ShowSettings())
    A_TrayMenu.Add(Msg("menuCheck"), (*) => ShowCheck())
    A_TrayMenu.Add()
    A_TrayMenu.Add(Msg("menuAutoStart"), (name, *) => (SetAutoStart(!AutoStarts()), MarkAutoStart()))
    A_TrayMenu.Add(Msg("menuExit"), (*) => ExitApp())
    A_TrayMenu.Default := Msg("menuOpen", Cfg.hotkeyLabel)
    MarkAutoStart()
    A_IconHidden := false
}

MarkAutoStart() {
    if AutoStarts()
        A_TrayMenu.Check(Msg("menuAutoStart"))
    else
        A_TrayMenu.Uncheck(Msg("menuAutoStart"))
}

AutoStartLink() => A_Startup "\GpmQuickAccess.lnk"

; 自動起動の登録が、いま動いているこのファイルを指しているか。フォルダーを移したあとの古い登録は、無いものとみなす
AutoStarts() {
    try {
        FileGetShortcut(AutoStartLink(), &target, , &args)
        return A_IsCompiled ? target = A_ScriptFullPath : InStr(args, A_ScriptFullPath) > 0
    }
    return false
}

SetAutoStart(on) {
    if on
        FileCreateShortcut(A_IsCompiled ? A_ScriptFullPath : A_AhkPath, AutoStartLink(), A_ScriptDir
            , A_IsCompiled ? "" : '"' A_ScriptFullPath '"', APP_NAME)
    else if FileExist(AutoStartLink())
        FileDelete(AutoStartLink())
}

; ---------- 窓の共通部分 ----------

; 同じ種類の窓は1つだけ開く
class Windows {
    static open := Map()

    static New(kind, title) {
        if this.open.Has(kind)
            this.Close(kind)
        g := Gui("-MinimizeBox -MaximizeBox", title " - " APP_NAME)
        g.BackColor := "FFFFFF", g.MarginX := 28, g.MarginY := 24
        g.SetFont("s10 c" UI_INK, UiFont())
        g.OnEvent("Close", (*) => this.Close(kind)), g.OnEvent("Escape", (*) => this.Close(kind))
        this.open[kind] := g
        return g
    }

    static Close(kind) {
        if kind = "settings"
            KeyCapture.Stop()
        if this.open.Has(kind)
            this.open.Delete(kind).Destroy()
    }
}

Heading(g, text, options) {
    g.SetFont("s12 w600")
    g.AddText(options, text)
    g.SetFont("s10 w400")
}

; ---------- 使い方 ----------

; 書き込めたら true。書き込めない場所に置かれているときは、その場所を伝える
TrySave(fn) {
    try {
        fn()
        return true
    }
    MsgBox(Msg("setFailed", Cfg.path), APP_NAME, "Icon!")
    return false
}

ShowGuide(options := "") {
    if !Cfg.exists && TrySave(() => SaveSetting(Cfg.path, "General", "AutoFill", "1"))
        Cfg.exists := true
    g := Windows.New("guide", Msg("guideTitle"))
    chrome := ChromeDir() != "" || Cfg.testLaunch != "", ready := chrome && IsInstalled()
    Heading(g, Msg("guideSetup"), "w460")
    g.AddText("w460 y+8", Msg(!chrome ? "guideNoChrome" : ready ? "guideReady" : "guideNotReady"))
    if chrome && !ready {
        g.AddEdit("w300 y+12 ReadOnly -Tabstop", "chrome://password-manager/settings")
        copy := g.AddButton("x+8 yp-1", Msg("guideCopy"))
        copy.OnEvent("Click", (*) => (A_Clipboard := "chrome://password-manager/settings", copy.Text := Msg("guideCopied")))
    }
    Heading(g, Msg("guideHowTo"), "xm y+24 w460")
    g.AddText("w460 y+8", Msg("guideSteps", Cfg.hotkeyLabel))
    auto := g.AddCheckbox("xm y+24" (AutoStarts() ? " Checked" : ""), Msg("menuAutoStart"))
    auto.OnEvent("Click", (*) => (SetAutoStart(auto.Value), MarkAutoStart()))
    done := g.AddButton("xm y+24 w96 Default", Msg("close"))
    done.OnEvent("Click", (*) => Windows.Close("guide"))
    g.Show(options)
    if options = ""
        done.Focus()
    ; 登録が終わったら、準備の表示を入れ替える
    if !ready
        SetTimer(Recheck, 1500)
    Recheck() {
        if !Windows.open.Has("guide") || Windows.open["guide"] != g
            SetTimer(Recheck, 0)
        else if ChromeDir() != "" && IsInstalled()
            SetTimer(Recheck, 0), ShowGuide("NA")
    }
    return g
}

; ---------- 設定 ----------

ShowSettings(problem := "") {
    g := Windows.New("settings", Msg("setTitle"))
    draft := {hotkey: Cfg.hotkey, services: Cfg.services.Clone()}
    row(label, first := false) => g.AddText("xm w170 " (first ? "" : "y+18"), label)

    if problem != "" {
        g.SetFont("c" UI_RED), g.AddText("w500", problem), g.SetFont("c" UI_INK)
    }
    row(Msg("setHotkey"), problem = "")
    keyText := g.AddEdit("x+0 yp-3 w200 ReadOnly -Tabstop", KeyLabel(draft.hotkey))
    change := g.AddButton("x+8 yp-1 w96", Msg("setChange"))
    change.OnEvent("Click", (*) => KeyCapture.Start(draft, keyText, change))

    row(Msg("setClear"))
    seconds := g.AddEdit("x+0 yp-3 w56 Number Right", Round(Cfg.clearMs / 1000))
    g.AddText("x+8 yp+3", Msg("setSeconds"))

    row(Msg("setLanguage"))
    codes := ["auto", "ja", "en"]
    for i, code in codes
        if code = Cfg.language
            chosen := i
    lang := g.AddDropDownList("x+0 yp-3 w200 Choose" (chosen ?? 1), [Msg("setLangAuto"), "日本語", "English"])

    profiles := GpmProfiles(), profile := 0
    if profiles.Length > 1 {
        row(Msg("setProfile"))
        for i, name in profiles
            if name = ProfileDir()
                current := i
        profile := g.AddDropDownList("x+0 yp-3 w200 Choose" (current ?? 1), profiles)
    }

    check(label, on, options := "y+10") => g.AddCheckbox("xm w500 " options (on ? " Checked" : ""), label)
    fill := check(Msg("setFill"), Cfg.autoFill, "y+22")
    probe := check(Msg("setProbe"), Cfg.probe)
    auto := check(Msg("setAutoStart"), AutoStarts())

    g.AddText("xm y+24 w500", Msg("setServices"))
    list := g.AddListView("xm y+6 w500 r7 -Multi NoSortHdr", [Msg("setApp"), Msg("setTerm")])
    Refill()
    list.OnEvent("DoubleClick", (*) => EditRow())
    g.AddButton("xm y+8 w96", Msg("setAdd")).OnEvent("Click", (*) => EditRow(true))
    g.AddButton("x+8 w96", Msg("setEdit")).OnEvent("Click", (*) => EditRow())
    g.AddButton("x+8 w96", Msg("setDelete")).OnEvent("Click", (*) => DeleteRow())
    learn := check(Msg("setLearn"), Cfg.learn, "y+14")

    save := g.AddButton("xm y+26 w96 Default", Msg("save"))
    save.OnEvent("Click", (*) => Apply())
    g.AddButton("x+8 w96", Msg("cancel")).OnEvent("Click", (*) => Windows.Close("settings"))
    g.Show()
    save.Focus()
    return g

    Refill() {
        list.Delete()
        for exe, term in draft.services
            list.Add(, exe, term)
        list.ModifyCol(1, 270), list.ModifyCol(2, 200)
    }
    EditRow(new := false) {
        exe := !new && (n := list.GetNext()) ? list.GetText(n, 1) : ""
        g.Opt("+OwnDialogs")
        if exe = "" {
            if !new
                return
            answer := InputBox(Msg("setAskApp"), Msg("setTitle"), "w420 h130")
            if answer.Result != "OK" || !(exe := Trim(RegExReplace(StrLower(answer.Value), '[=;\[\]\r\n"<>|*?]|^.*[\\/]')))
                return
            if !InStr(exe, ".")
                exe .= ".exe"
        }
        answer := InputBox(Msg("setAskTerm", exe), Msg("setTitle"), "w420 h130", draft.services.Get(exe, ""))
        if answer.Result = "OK" && Trim(answer.Value) != ""
            draft.services[exe] := Trim(answer.Value), Refill()
    }
    DeleteRow() {
        if n := list.GetNext()
            draft.services.Delete(list.GetText(n, 1)), Refill()
    }
    Apply() {
        KeyCapture.Stop()
        ; 使えないキーを保存すると呼び出せなくなるので、先に登録できるかを確かめる
        if draft.hotkey != Cfg.hotkey && !RegisterHotkey(draft.hotkey) {
            g.Opt("+OwnDialogs"), MsgBox(Msg("setHotkeyBad", KeyLabel(draft.hotkey)), APP_NAME, "Icon!")
            return
        }
        if !TrySave(Write) {
            if draft.hotkey != Cfg.hotkey
                try Hotkey(draft.hotkey, "Off")
            return
        }
        try SetAutoStart(auto.Value)
        Windows.Close("settings")
        ; 保存したキーは ApplyConfig が登録し直す
        if draft.hotkey != Cfg.hotkey
            try Hotkey(draft.hotkey, "Off")
        ApplyConfig()
    }
    Write() {
        put(key, value) => SaveSetting(Cfg.path, "General", key, value)
        put("Hotkey", draft.hotkey)
        put("ClearSeconds", RegExMatch(seconds.Value, "^\d{1,4}$") ? Min(Max(Integer(seconds.Value), 1), 600) : Round(Cfg.clearMs / 1000))
        put("Language", codes[lang.Value])
        put("AutoFill", fill.Value), put("ProbeUnknownField", probe.Value), put("Learn", learn.Value)
        if profile
            put("Profile", profile.Text)
        SaveServices(draft.services)
    }
}

; 初期値と違うものだけを書く。初期値を消したときは、空の値で打ち消す
SaveServices(services) {
    saved := ReadIni(Cfg.path)["services"]
    for exe, term in services
        if (saved.Has(exe) ? saved[exe] : DEFAULT_SERVICES.Get(exe, "")) !== term
            SaveSetting(Cfg.path, "Services", exe, term)
    for exe in saved.Clone()
        if !services.Has(exe) && !DEFAULT_SERVICES.Has(exe)
            SaveSetting(Cfg.path, "Services", exe)
    for exe in DEFAULT_SERVICES
        if !services.Has(exe)
            SaveSetting(Cfg.path, "Services", exe, "")
}

; 押されたキーの組み合わせを読み取る。待っている間に窓を閉じたら、読み取りもやめる
class KeyCapture {
    static ih := 0

    static Stop() {
        if this.ih && this.ih.InProgress
            this.ih.Stop()
    }

    static Start(draft, show, button) {
        if this.ih && this.ih.InProgress
            return
        show.Value := Msg("setPress"), button.Enabled := false
        try Hotkey(Cfg.hotkey, "Off")
        ih := this.ih := InputHook("L0 T15")
        ih.KeyOpt("{All}", "ES")
        ih.KeyOpt("{LCtrl}{RCtrl}{LShift}{RShift}{LAlt}{RAlt}{LWin}{RWin}", "-E -S")
        ih.Start(), ih.Wait()
        ; 押した瞬間の修飾キーを使う（すぐに離されても取りこぼさない）
        mods := ""
        for mark in ["^", "+", "!", "#"]
            mods .= InStr(ih.EndMods, mark) ? mark : ""
        try Hotkey(Cfg.hotkey, "On")
        problem := ""
        if ih.EndReason = "EndKey" && ih.EndKey != "Escape" {
            key := mods ih.EndKey
            if mods = "" && !(ih.EndKey ~= "^F\d+$")
                problem := Msg("setNeedModifier")
            else if !this.Usable(key, ih.EndKey)
                problem := Msg("setHotkeyBad", KeyLabel(key))
            else
                draft.hotkey := key
        }
        try {
            show.Value := KeyLabel(draft.hotkey), button.Enabled := true
            if problem != ""
                show.Gui.Opt("+OwnDialogs"), MsgBox(problem, APP_NAME, "Icon!")
        }
    }

    ; 修飾キーを表す記号と、クリップボードを残すキーは使えない
    static Usable(key, last) => !InStr("^+!#<>*~$``;", last) && key != Cfg.keepKey
}

; ---------- 動作の確認 ----------

ShowCheck() {
    g := Windows.New("check", Msg("checkTitle"))
    list := g.AddListView("w520 r6 -Multi -Hdr", ["", "", ""])
    list.ModifyCol(1, 190), list.ModifyCol(2, 70), list.ModifyCol(3, 240)
    note := g.AddText("xm y+12 w520", Msg("checkRunning"))
    log := g.AddCheckbox("xm y+16 w520" (Cfg.debug ? " Checked" : ""), Msg("checkLog"))
    log.OnEvent("Click", (*) => TrySave(() => SaveSetting(Cfg.path, "General", "Debug", log.Value)) ? (Cfg.debug := log.Value, Log("log on"), open.Enabled := FileExist(LogPath()) != "") : 0)
    copy := g.AddButton("xm y+18 w130 Disabled", Msg("checkCopy"))
    copy.OnEvent("Click", (*) => A_Clipboard := report)
    open := g.AddButton("x+8 w130" (FileExist(LogPath()) ? "" : " Disabled"), Msg("checkLogOpen"))
    open.OnEvent("Click", (*) => Run('notepad.exe "' LogPath() '"'))
    g.AddButton("x+8 w96", Msg("close")).OnEvent("Click", (*) => Windows.Close("check"))
    g.Show()
    report := APP_NAME " " APP_VERSION "`r`nWindows " A_OSVersion "`r`n"
    for r in RunChecks() {
        mark := r.ok ? Msg("checkOk") : Msg("checkNg")
        report .= r.name ": " mark " " r.detail "`r`n"
        try list.Add(, r.name, mark, r.detail)
        catch
            return
    }
    note.Value := Msg("checkNote"), copy.Enabled := true
    try g.Show()
    return g
}

; アカウントやサービスの名前は結果に入れない
RunChecks() {
    ; 入れる途中だったら終わるのを待ち、選ぶのを待っているだけなら、やめる
    while S.busy || S.delivering
        Sleep(100)
    S.armed := false, S.busy := true
    try return Examine()
    finally S.busy := false
}

Examine() {
    out := []
    add(key, ok, detail := "") => (out.Push({name: Msg(key), ok: ok != 0, detail: detail}), ok != 0)
    add("checkApp", true, APP_VERSION (A_IsCompiled ? "" : " / AutoHotkey " A_AhkVersion) (A_IsAdmin ? " / admin" : ""))
    dir := ChromeDir()
    if !add("checkChrome", dir != "", dir = "" ? Msg("checkMissing") : FileGetVersion(dir "\chrome.exe"))
        return out
    if !add("checkInstalled", IsInstalled(), IsInstalled() ? ProfileDir() : Msg("checkNotRegistered"))
        return out
    try gpm := FindGpm() || OpenWindow()
    catch
        gpm := 0
    if !add("checkWindow", gpm, gpm ? "" : Msg("checkMissing"))
        return out
    try if WinGetMinMax(gpm) = -1
        WinRestore(gpm)
    box := 0, ok := false
    try box := ApplySearch(gpm, "", &ok)
    add("checkPage", PageAddress(gpm) != "", PageAddress(gpm) != "" ? "" : Msg("checkMissing"))
    add("checkSearch", box && ok, !box ? Msg("checkMissing") : ok ? "" : Msg("checkNoInput"))
    try HideGpm(gpm)
    return out
}
