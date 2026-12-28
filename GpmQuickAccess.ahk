; Google パスワード マネージャー（GPM）をホットキーで呼び出し、コピーしたら元の窓に貼り付ける常駐スクリプト。
; 読み戻すのは ID と、呼び出し元の欄の中身だけ。GPM がコピーしたパスワードは読まない。
#Requires AutoHotkey v2.0 64-bit
#SingleInstance Force
#Include Uia.ahk
#Include Guess.ahk
#Include Search.ahk
#Include Fill.ahk

Persistent()
SetTitleMatchMode(2)
SetKeyDelay(20, 20)
CoordMode("ToolTip", "Screen")

global Cfg := LoadConfig(A_Args.Length ? A_Args[1] : A_ScriptDir "\config.ini")
; origin: 呼び出し元の窓 / armed: コピーされたら貼り付ける状態か / clearSeq: 消す予定のコピーの通し番号
global S := {origin: 0, term: "", openedAt: 0, armed: false, busy: false, clearSeq: 0, copySeq: 0
    ; auto: ID とパスワードをまとめて入れる途中か / step: GPM の画面でどこまで進んだか / passwordFor: ID まで入れた窓
    , auto: false, step: "", front: "", count: -1, delivering: false, deliveredAt: 0, card: 0, passwordFor: 0, idAt: 0}

try Hotkey(Cfg.hotkey, (*) => Toggle())
catch as e {
    MsgBox("ホットキー " Cfg.hotkey " を登録できません。config.ini の Hotkey を変えてください。`n" e.Message, "GPM Quick Access", "Icon!")
    ExitApp(1)
}
Hotkey(Cfg.keepKey, (*) => KeepClipboard(), "Off")
OnClipboardChange(ClipboardChanged)
OnExit((*) => (S.clearSeq ? ClearClipboard() : 0, 0))

A_IconTip := "GPM Quick Access"
A_TrayMenu.Delete()
A_TrayMenu.Add("パスワードマネージャーを開く / 隠す", (*) => Toggle())
A_TrayMenu.Add("クリップボードを今すぐ消す", (*) => ClearNow())
A_TrayMenu.Add("設定ファイルを開く", (*) => Run('notepad.exe "' Cfg.path '"'))
A_TrayMenu.Add("設定を読み直す", (*) => Reload())
A_TrayMenu.Add("終了", (*) => ExitApp())

; ---------- 開く・隠す ----------

Toggle() {
    if S.busy || S.delivering
        return
    S.busy := true
    try {
        active := WinExist("A")
        gpm := FindGpm()
        if gpm && active = gpm {
            S.armed := false
            HideGpm(gpm)
            Log("hide returned=" FocusOrigin())
        } else if gpm && active && active = S.passwordFor && S.card && A_TickCount - S.idAt < 120000 {
            ; ID まで入れた窓でもう一度押したら、いま選ばれている欄にパスワードだけを入れる
            S.passwordFor := 0
            DeliverPassword(gpm, false)
        } else
            OpenGpm(gpm, active)
    } catch as e {
        Log("Toggle: " e.Message " (" e.Line ")")
        Tip("うまく開けませんでした: " e.Message, 4000)
    } finally
        S.busy := false
}

OpenGpm(gpm, active) {
    term := active ? GuessTerm(active, Cfg.services) : ""
    ; 同じ窓から続けて呼んだときは、開いていた画面をそのまま見せる（ID → パスワードと続けてコピーするため）
    again := gpm && active && active = S.origin && term = S.term && A_TickCount - S.openedAt < Cfg.sessionMs
    if !gpm {
        if !IsInstalled() {
            ShowInstallGuide()
            return
        }
        Run(Cfg.launch)
        deadline := A_TickCount + 10000
        while !(gpm := FindGpm()) {
            if A_TickCount > deadline
                throw Error("10秒待っても窓が出ませんでした")
            Sleep(100)
        }
    }
    S.origin := active, S.term := term, S.openedAt := A_TickCount, S.armed := active != 0
    if WinGetMinMax(gpm) = -1
        WinRestore(gpm)
    WinActivate(gpm)
    if !WinWaitActive(gpm, , 3)
        throw Error("窓を前面に出せませんでした")
    ; 時間切れなどで一覧に戻っていたら、続きの呼び出しでも検索し直す
    if DismissTimeout(gpm)
        Log("timeout dialog closed")
    if !again || OnListPage(gpm)
        FillSearch(gpm, term)
    S.passwordFor := 0, S.card := 0, S.count := -1, S.step := "list"
    S.auto := Cfg.autoFill && active && term != "" && CanAutoFill(active)
    Log("open term=[" term "] again=" again " auto=" S.auto)
    if S.auto
        SetTimer(AutoStep, 200)
    else if S.armed
        Tip("コピーすると「" ShortTitle(active) "」に貼り付けます（Shift を押しながらなら、コピーだけ）", 3500, gpm)
}

FillSearch(gpm, term) {
    box := ApplySearch(gpm, term, &ok)
    if !box {
        Log("search box not found")
        Tip("検索欄が見つかりませんでした。手で検索してください", 4000, gpm)
        return
    }
    try Uia.Focus(box)
    if !WinActive(gpm)
        return
    if !ok {
        Log("SetValue failed; typing instead")
        Send("^a"), SendText(term)
    }
    ; 推定が外れていたら、そのまま打ち直せるように全選択しておく
    if term != ""
        Send("^a")
}

; ---------- ID とパスワードをまとめて入れる ----------

; GPM の画面を見ながら、候補が1つなら代わりに押す。選ぶ必要があるときは、使う人が押すのを待つ
AutoStep() {
    gpm := FindGpm()
    if !S.auto || !S.armed || !gpm || A_TickCount - S.openedAt > Cfg.sessionMs {
        SetTimer(AutoStep, 0)
        return
    }
    if S.busy
        return
    if !WinActive(gpm) {
        ; Windows Hello の窓が出ている間などは待つ
        try front := WinGetProcessName("A")
        catch
            front := "?"
        if front != S.front
            Log("waiting: front=" front)
        S.front := front
        return
    }
    S.front := ""
    try {
        list := OnListPage(gpm)
        if list && S.step != "list"
            return
        items := list ? ListRows(gpm) : FindCards(gpm)
        ; 表示が落ち着くまで待つ（2回続けて同じ数なら進む）
        if items.Length != S.count {
            S.count := items.Length
            return
        }
        S.count := -1
        if list {
            Log("rows=" items.Length)
            S.step := "opening"
            if items.Length = 1
                Uia.Invoke(items[1])
            else
                Tip(items.Length ? items.Length " 件あります。使うものをクリックしてください" : "「" S.term "」は見つかりません。検索し直してください", 5000, gpm)
        } else if items.Length {
            Log("cards=" items.Length)
            SetTimer(AutoStep, 0)
            if items.Length = 1 && items[1].user {
                S.card := items[1]
                Uia.Invoke(items[1].user)
            } else if items.Length = 1
                S.auto := false, Tip("ユーザー名が保存されていません。パスワード欄をクリックしてから呼び出し、コピーしてください", 5000, gpm)
            else
                Tip("アカウントが " items.Length " 件あります。使うほうの、ユーザー名のコピーを押してください", 6000, gpm)
        }
    } catch as e
        Log("AutoStep: " e.Message)
}

; 押されたのがどのアカウントのユーザー名のコピーかを調べる。違うボタンなら 0
CopiedCard(gpm) {
    if S.card
        return S.card
    try for card in FindCards(gpm)
        if card.user && Uia.Flag(card.user, Uia.HAS_FOCUS)
            return card
    return 0
}

DeliverBoth(gpm, card) {
    id := A_Clipboard
    S.auto := false, S.armed := false, S.delivering := true, S.card := card
    try {
        WinMinimize(gpm)
        if !FocusOrigin()
            throw Error("元の窓に戻れませんでした")
        WaitKeysUp()
        Sleep(Cfg.pasteDelay)
        problem := PutId(S.origin, id)
        Log("id ok=" (problem = ""))
        if problem != "" {
            Tip(problem, 6000)
            return
        }
        S.passwordFor := S.origin, S.idAt := A_TickCount
    } catch as e {
        Log("DeliverBoth: " e.Message)
        Tip(e.Message, 5000)
        return
    } finally {
        S.delivering := false, S.deliveredAt := A_TickCount
        ScheduleClear(ClipSeq(), Cfg.clearMs)
    }
    DeliverPassword(gpm, true)
}

DeliverPassword(gpm, tab) {
    S.delivering := true
    try {
        ready := GoToPassword(S.origin, tab)
        Log("password field=" ready)
        if !ready {
            Tip(tab ? "ID を入れました。パスワード欄が出たらクリックして、もう一度 " Cfg.hotkeyLabel : "パスワード欄ではないようなので、入れていません", 6000)
            return
        }
        seq := ClipSeq()
        ; まず GPM を後ろに置いたまま押す。だめなら前面に出して押す（Windows Hello が出たら通すのを待つ）
        try Uia.Invoke(S.card.password)
        if !WaitCopy(gpm, seq, 1200) {
            Log("copy needs front")
            WinRestore(gpm), WinActivate(gpm), WinWaitActive(gpm, , 2), Sleep(200)
            Uia.Invoke(S.card.password)
            if !WaitCopy(gpm, seq, 60000)
                throw Error("GPM からパスワードをコピーできませんでした")
            Sleep(100)
        }
        WinMinimize(gpm)
        if !FocusOrigin()
            throw Error("元の窓に戻れなかったので、パスワードは入れていません")
        WaitKeysUp()
        Sleep(Cfg.pasteDelay)
        Press(S.origin, "^v")
        S.passwordFor := 0
        Log("password sent")
        Tip("ID とパスワードを入れました。確かめてからサインインしてください", 4000)
    } catch as e {
        Log("DeliverPassword: " e.Message)
        Tip(e.Message, 5000)
    } finally {
        S.delivering := false, S.deliveredAt := A_TickCount
        ScheduleClear(ClipSeq(), Cfg.clearMs)
        if Cfg.afterCopy = "close" && !S.passwordFor && WinExist(gpm)
            WinClose(gpm)
    }
}

; GPM の Chrome がクリップボードに書くのを待つ
WaitCopy(gpm, seq, ms) {
    deadline := A_TickCount + ms
    while A_TickCount < deadline {
        if ClipSeq() != seq && CopiedByGpm(gpm)
            return true
        Sleep(30)
    }
    return false
}

CopiedByGpm(gpm) {
    DllCall("GetWindowThreadProcessId", "ptr", DllCall("GetClipboardOwner", "ptr"), "uint*", &pid := 0)
    return pid && pid = WinGetPID(gpm)
}

WaitKeysUp() {
    for key in ["Ctrl", "Shift", "Alt", "LWin", "RWin", "LButton", "Enter", "Space"]
        KeyWait(key, "T2")
}

HideGpm(gpm) => Cfg.afterCopy = "close" ? WinClose(gpm) : WinMinimize(gpm)

FocusOrigin() {
    if !S.origin || !WinExist(S.origin)
        return false
    if WinGetMinMax(S.origin) = -1
        WinRestore(S.origin)
    WinActivate(S.origin)
    return WinWaitActive(S.origin, , 2) != 0
}

; ---------- コピーの検知と貼り付け ----------

ClipboardChanged(type) {
    if type = 0 || !DllCall("IsClipboardFormatAvailable", "uint", 13)
        return
    if !(gpm := FindGpm())
        return
    ; 自分で入力している間のコピーは、その処理の側で扱う。遅れて届いた分も消せるように番号だけ更新する
    if S.delivering
        return
    if !S.armed && A_TickCount - S.deliveredAt < 3000 && CopiedByGpm(gpm) {
        if S.clearSeq
            S.clearSeq := ClipSeq()
        return
    }
    ; コピーした側が GPM と同じ Chrome か。別の Chrome の窓でのコピーは対象にしない
    pid := WinGetPID(gpm)
    if !CopiedByGpm(gpm) {
        if S.armed
            Log("copy ignored: from another app")
        return
    }
    active := WinExist("A")
    try if active && active != gpm && WinGetPID(active) = pid {
        Log("copy ignored: another Chrome window is active")
        return
    }
    S.copySeq := DllCall("GetClipboardSequenceNumber", "uint")
    SetTimer(HandleCopy, -30)
}

HandleCopy() {
    seq := S.copySeq
    if !(gpm := FindGpm())
        return
    ; Windows Hello の窓が閉じて GPM に戻るまで少し待つ
    if !WinWaitActive(gpm, , 1.5) || ClipSeq() != seq {
        Log("copy ignored: gpm active=" (WinActive(gpm) != 0) " same copy=" (ClipSeq() = seq))
        return
    }
    Log("copy detected armed=" S.armed " shift=" GetKeyState("Shift", "P") " sec=" Round((A_TickCount - S.openedAt) / 1000) " origin=" (WinExist(S.origin) != 0))
    ScheduleClear(seq, Cfg.clearMs)
    sec := Round(Cfg.clearMs / 1000)
    if GetKeyState("Shift", "P") || !S.armed || A_TickCount - S.openedAt > Cfg.sessionMs || !WinExist(S.origin) {
        Tip("コピーしました。" sec " 秒後に消します（" Cfg.keepLabel " で残す）", 3000)
        return
    }
    if S.auto && (card := CopiedCard(gpm)) {
        DeliverBoth(gpm, card)
        return
    }
    S.auto := false, S.armed := false, S.openedAt := A_TickCount
    HideGpm(gpm)
    pasted := false
    if FocusOrigin() {
        WaitKeysUp()
        Sleep(Cfg.pasteDelay)
        ; 直前にもう一度、貼り付け先とコピー内容が変わっていないことを確かめる
        if WinActive(S.origin) && ClipSeq() = seq {
            Send("^v")
            pasted := true
        }
    }
    Log("pasted=" pasted " origin active=" (WinActive(S.origin) != 0))
    if pasted
        Tip("貼り付けました。入っていなければ、欄をクリックして Ctrl+V（" sec " 秒後に消します。" Cfg.keepLabel " で残す）", 5000)
    else if ClipSeq() = seq {
        ScheduleClear(seq, Max(Cfg.clearMs, 30000))
        Tip("元の窓に戻れなかったので、貼り付けていません。30 秒以内に Ctrl+V で貼り付けてください", 5000)
    }
}

; ---------- クリップボードの消去 ----------

ClipSeq() => DllCall("GetClipboardSequenceNumber", "uint")

ScheduleClear(seq, ms) {
    S.clearSeq := seq
    SetTimer(ClearClipboard, -ms)
    Hotkey(Cfg.keepKey, "On")
}

; そのあと別のものがコピーされていたら、何もしない
ClearClipboard() {
    if S.clearSeq && ClipSeq() = S.clearSeq && !EmptyClipboard() {
        SetTimer(ClearClipboard, -500)
        return
    }
    Log("cleared")
    StopClear()
}

KeepClipboard() {
    StopClear()
    Tip("クリップボードを残します", 2000)
}

StopClear() {
    S.clearSeq := 0
    SetTimer(ClearClipboard, 0)
    Hotkey(Cfg.keepKey, "Off")
}

ClearNow() {
    ok := EmptyClipboard()
    if ok
        StopClear()
    Tip(ok ? "クリップボードを消しました" : "ほかのアプリが使用中で、消せませんでした", 2000)
}

EmptyClipboard() {
    loop 10 {
        if DllCall("OpenClipboard", "ptr", A_ScriptHwnd) {
            ok := DllCall("EmptyClipboard")
            DllCall("CloseClipboard")
            return ok != 0
        }
        Sleep(30)
    }
    return false
}

; ---------- GPM の窓 ----------

FindGpm() {
    for hwnd in WinGetList("ahk_class Chrome_WidgetWin_1") {
        try {
            if WinGetTitle(hwnd) = "" || DllCall("GetWindow", "ptr", hwnd, "uint", 4, "ptr")
                continue
            if Cfg.testTitle != "" {
                if InStr(WinGetTitle(hwnd), Cfg.testTitle)
                    return hwnd
                continue
            }
            ; Chrome は長いアプリIDの中ほどを省くので、頭と末尾で照合する
            id := WindowAppId(hwnd)
            if InStr(id, "_crx_" SubStr(Cfg.appId, 1, 10)) && SubStr(id, -10) = SubStr(Cfg.appId, -10)
                return hwnd
        }
    }
    return 0
}

WindowAppId(hwnd) {
    iid := Buffer(16), key := Buffer(20), value := Buffer(24, 0)
    DllCall("ole32\CLSIDFromString", "wstr", "{886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99}", "ptr", iid)
    DllCall("ole32\CLSIDFromString", "wstr", "{9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3}", "ptr", key)
    NumPut("uint", 5, key, 16)
    if DllCall("shell32\SHGetPropertyStoreForWindow", "ptr", hwnd, "ptr", iid, "ptr*", &store := 0) || !store
        return ""
    store := ComValue(13, store)
    ComCall(5, store, "ptr", key, "ptr", value)
    text := NumGet(value, 0, "ushort") = 31 ? StrGet(NumGet(value, 8, "ptr"), "UTF-16") : ""
    DllCall("ole32\PropVariantClear", "ptr", value)
    return text
}

IsInstalled() {
    apps := EnvGet("LOCALAPPDATA") "\Google\Chrome\User Data\" Cfg.profile "\Web Applications\"
    return Cfg.testTitle != "" || DirExist(apps "_crx_" Cfg.appId) || DirExist(apps "Manifest Resources\" Cfg.appId)
}

ShowInstallGuide() {
    MsgBox("パスワードマネージャーが、まだアプリとして登録されていません。Chrome で一度だけ次の操作をしてください。`n`n"
        "1. 右上の「︙」→「パスワードと自動入力」→「Google パスワード マネージャー」`n"
        "2. 左の「設定」→「ショートカットを追加」`n"
        "3. 出てきた窓で「インストール」`n`n"
        "そのあと、もう一度ホットキーを押してください。", "GPM Quick Access", "Iconi")
}

; ---------- 設定・表示 ----------

LoadConfig(path) {
    raw := Map("general", Map(), "services", Map()), section := "general"
    if FileExist(path)
        loop parse FileRead(path, "UTF-8"), "`n", "`r" {
            line := Trim(A_LoopField)
            if line = "" || SubStr(line, 1, 1) = ";"
                continue
            if RegExMatch(line, "^\[(.+)\]$", &m) {
                section := StrLower(m[1])
                if !raw.Has(section)
                    raw[section] := Map()
            } else if pos := InStr(line, "=")
                raw[section][StrLower(Trim(SubStr(line, 1, pos - 1)))] := Trim(SubStr(line, pos + 1))
        }
    g := raw["general"]
    get(name, default) => g.Has(name) && g[name] != "" ? g[name] : default
    number(name, default, low, high) => IsNumber(v := get(name, default)) ? Min(Max(v, low), high) : default
    c := {path: path, services: raw["services"]}
    c.hotkey := get("hotkey", "^+Space")
    c.keepKey := get("keepkey", "^+Backspace")
    label(key) => StrReplace(StrReplace(StrReplace(StrReplace(key, "+", "Shift+"), "^", "Ctrl+"), "!", "Alt+"), "#", "Win+")
    c.keepLabel := label(c.keepKey), c.hotkeyLabel := label(c.hotkey)
    c.autoFill := get("autofill", "1") = "1"
    c.useUia := get("testnouia", "0") != "1"
    c.clearMs := Round(number("clearseconds", 10, 1, 600) * 1000)
    c.sessionMs := Round(number("sessionminutes", 3, 0.1, 60) * 60000)
    c.pasteDelay := Round(number("pastedelayms", 150, 0, 5000))
    c.afterCopy := StrLower(get("aftercopy", "minimize"))
    c.profile := get("profile", "Default")
    c.appId := "kajebgjangihfbkjfejcanhanjmmbcfd"
    c.debug := get("debug", "0") = "1"
    c.testTitle := get("testtitle", "")
    chrome := ""
    for hive in ["HKLM", "HKCU"]
        try {
            chrome := RegRead(hive "\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe")
            break
        }
    SplitPath(chrome, , &dir)
    c.launch := get("testlaunch", '"' dir '\chrome_proxy.exe" --profile-directory="' c.profile '" --app-id=' c.appId)
    return c
}

ShortTitle(hwnd) {
    try title := WinGetTitle(hwnd)
    catch
        title := ""
    if title = ""
        try title := WinGetProcessName(hwnd)
    return StrLen(title) > 30 ? SubStr(title, 1, 30) "…" : title
}

Tip(text, ms, hwnd := 0) {
    if hwnd {
        WinGetPos(&x, &y, &w, &h, hwnd)
        ToolTip(text, x + 16, y + h - 48)
    } else
        ToolTip(text)
    SetTimer(() => ToolTip(), -ms)
}

; Debug=1 のときだけ動作の流れを書く。クリップボードの中身は書かない
Log(text) {
    if Cfg.debug
        try FileAppend(FormatTime(, "HH:mm:ss") "." A_MSec " " text "`n", A_ScriptDir "\debug.log", "UTF-8")
}
