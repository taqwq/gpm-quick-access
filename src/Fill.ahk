; 呼び出し元の窓の入力欄に、ID とパスワードを入れる。アプリごとの設定は使わない。

; 全選択とコピーを送ると困るアプリ（ターミナルでは Ctrl+C が実行の中断になる）と、
; クリップボードが別の PC に渡るアプリ（遠隔操作）では、自動入力をしない
CanAutoFill(hwnd) {
    try exe := WinGetProcessName(hwnd)
    catch
        return false
    return !(exe ~= "i)^(explorer|windowsterminal|openconsole|conhost|cmd|powershell|pwsh|powershell_ise|mintty|putty|kitty|wezterm-gui|alacritty|winscp|filezilla|notepad|code|cursor|antigravity|devenv|idea64|pycharm64|spyder|winword|excel|powerpnt|onenote|mstsc|msrdc|vmconnect|vmware|virtualboxvm)\.exe$")
}

; 管理者として動いているアプリには、Windows の決まりでキーを送れない
IsElevated(hwnd) {
    if A_IsAdmin
        return false
    try pid := WinGetPID(hwnd)
    catch
        return false
    if !(process := DllCall("OpenProcess", "uint", 0x1000, "int", 0, "uint", pid, "ptr"))
        return A_LastError = 5
    elevated := 0
    if DllCall("advapi32\OpenProcessToken", "ptr", process, "uint", 8, "ptr*", &token := 0) {
        DllCall("advapi32\GetTokenInformation", "ptr", token, "int", 20, "uint*", &elevated, "uint", 4, "uint*", &size := 0)
        DllCall("CloseHandle", "ptr", token)
    } else
        elevated := A_LastError = 5
    DllCall("CloseHandle", "ptr", process)
    return elevated != 0
}

; いま選ばれている欄の種類を Windows に聞く。
; "password" = 伏せ字の欄、"text" = 普通の入力欄、"document" = 書き込める文書、"" = どれでもないか、アプリが教えてくれない
FieldKind() {
    if Cfg.useUia
        try {
            el := Uia.Focused()
            if Uia.Flag(el, Uia.IS_PASSWORD)
                return "password"
            type := Uia.Type(el)
            if type = Uia.EDIT || type = Uia.COMBO
                return "text"
            if type = Uia.DOCUMENT && !Uia.Flag(el, Uia.IS_READONLY)
                return "document"
        }
    return ""
}

PasswordField(win) {
    if Cfg.useUia
        try return Uia.First(Uia.FromWindow(win), Uia.IS_PASSWORD, "true")
    return 0
}

; アプリが入力欄を Windows に見せているか。ブラウザーのアドレス欄は数えない
ShowsFields(win) {
    if Cfg.useUia
        try for el in Uia.All(Uia.FromWindow(win), Uia.BY_TYPE, Uia.EDIT)
            if !IsAddressBar(el)
                return true
    return false
}

IsAddressBar(el) => Uia.ClassName(el) = "OmniboxViewViews" || Uia.AutomationId(el) = "urlbar-input"

; ID を入れる。入ったことを確かめられたら ""、だめなら理由を返す。
; パスワードだけの画面で呼ばれたときは "skip" を返す
PutId(win, id) {
    if FocusIdField(win) = "none" || FieldKind() = "password"
        return "skip"
    text := ReadField(win)
    if text == id {
        Press(win, "{End}")
        return ""
    }
    if text != "" {
        Press(win, "{Right}")
        return Msg("idNotEmpty", Cfg.hotkeyLabel)
    }
    SetClip(id)
    Press(win, "^v"), Sleep(150)
    if ReadField(win, id) == id {
        Press(win, "{End}")
        return ""
    }
    return Msg("idNotFocused", Cfg.hotkeyLabel)
}

; パスワード欄へ移る。
; "sure" = 伏せ字の欄だと Windows が答えた、"probed" = 1文字打っても読めなかった、"" = 入れてはいけない
GoToPassword(win, tab := true) {
    if FocusPassword(win)
        return "sure"
    ; 欄を見せるアプリなのに伏せ字の欄が無いなら、まだパスワードの画面ではない
    if ShowsFields(win) || FieldKind() = "text" || !Cfg.probe
        return ""
    if tab
        Press(win, "{Tab}"), Sleep(150)
    ; 何か読めたら普通の欄。移る先がなくて ID 欄に留まったときも、ここで止まる
    if ReadField(win) != "" {
        Press(win, "{End}")
        return ""
    }
    ; 空なら、無害な1文字を打って読み戻す。読めたら普通の欄なので、パスワードは入れない
    A_Clipboard := ""
    Press(win, "{Text}x"), Sleep(80)
    text := ReadField(win)
    Press(win, text = "" || text == "x" ? "{Backspace}" : "{Right}")
    Sleep(50)
    return text = "" ? "probed" : ""
}

FocusPassword(win) {
    if !Cfg.useUia
        return false
    if WinActive(win) && FieldKind() = "password"
        return true
    if el := PasswordField(win)
        try Uia.Focus(el), Sleep(100)
    return el && WinActive(win) && FieldKind() = "password"
}

; 伏せ字の欄のすぐ前にある入力欄。無ければ 0
IdField(win) {
    id := 0
    if Cfg.useUia
        try for el in Uia.All(Uia.FromWindow(win), Uia.BY_TYPE, Uia.EDIT) {
            if Uia.Flag(el, Uia.IS_PASSWORD)
                return id
            if !IsAddressBar(el)
                id := el
        }
    return 0
}

; 伏せ字の欄のすぐ前にある入力欄を選ぶ。伏せ字の欄しか無い画面なら "none" を返す
FocusIdField(win) {
    if Cfg.useUia
        try {
            if !PasswordField(win)
                return ""
            if !(id := IdField(win))
                return "none"
            Uia.Focus(id), Sleep(100)
        }
    return ""
}

; 欄の中身を読む。expect と同じ中身だと Windows から聞けたら、コピーはしない（履歴に残さないため）
ReadField(win, expect := "") {
    if Cfg.useUia && expect != ""
        try if WinActive(win) && Uia.GetValue(Uia.Focused()) == expect
            return expect
    A_Clipboard := ""
    Press(win, "^a"), Sleep(60), Press(win, "^c")
    return ClipWait(0.4) ? RTrim(A_Clipboard, "`r`n") : ""
}

; 窓が前面にあるときだけキーを送る
Press(win, keys) {
    if !WinActive(win)
        throw Error(Msg("interrupted"))
    SendEvent(keys)
}

; パスワードを貼り付ける。直前に、窓と欄をもう一度確かめる。
; 確かめてから届くまでの間を短くするため、キーはまとめて送る
PastePassword(win, how) {
    if how = "sure" && !FocusPassword(win)
        throw Error(Msg("fieldMoved", Cfg.hotkeyLabel))
    if how = "probed" && Hands.touched
        throw Error(Msg("touched", Cfg.hotkeyLabel))
    if !WinActive(win)
        throw Error(Msg("interrupted"))
    SendInput("^v")
}

; 欄を確かめてから貼り付けるまでの間に、使う人がその窓を触ったかを見る。
; 何のキーかは調べず、貼り付けが終わったら見るのをやめる
class Hands {
    static touched := false, hook := 0, win := 0

    static Watch(win) {
        this.touched := false, this.win := win
        if !this.hook {
            this.hook := InputHook("L0 V I1")
            this.hook.KeyOpt("{All}", "N")
            this.hook.OnKeyDown := (*) => this.Mark()
        }
        this.hook.Start()
        Hotkey("~*LButton", (*) => this.Mark(), "On")
    }

    static Mark() {
        if WinActive(this.win)
            this.touched := true
    }

    static Stop() {
        if this.hook
            this.hook.Stop()
        try Hotkey("~*LButton", "Off")
    }
}
