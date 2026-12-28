; 呼び出し元の窓の入力欄に、ID とパスワードを入れる。アプリごとの設定は使わない。
; 欄の中身は、全選択 → コピーで読み戻して確かめる。伏せ字の欄はコピーできないことを見分けに使う。

; 全選択とコピーを送ると困るアプリ（ターミナルでは Ctrl+C が実行の中断になる）では、自動入力をしない
CanAutoFill(hwnd) {
    try exe := WinGetProcessName(hwnd)
    catch
        return false
    return !(exe ~= "i)^(explorer|windowsterminal|openconsole|conhost|cmd|powershell|pwsh|powershell_ise|mintty|putty|kitty|wezterm-gui|alacritty|winscp|filezilla|notepad|code|cursor|antigravity|devenv|idea64|pycharm64|spyder|winword|excel|powerpnt|onenote)\.exe$")
}

; ID を入れる。入ったことを確かめられたら ""、だめなら理由を返す
PutId(win, id) {
    if Cfg.useUia
        FocusIdField(win)
    text := ReadField(win)
    if text == id {
        Press(win, "{End}")
        return ""
    }
    if text != "" {
        Press(win, "{Right}")
        return "ID 欄が空でないか、選ばれていません。ID 欄を空にしてクリックし、もう一度 " Cfg.hotkeyLabel
    }
    A_Clipboard := id
    Press(win, "^v"), Sleep(150)
    if ReadField(win) == id {
        Press(win, "{End}")
        return ""
    }
    return "ID 欄が選ばれていないようです。ID 欄をクリックして、もう一度 " Cfg.hotkeyLabel
}

; パスワード欄へ移る。いまの欄がパスワード欄とみなせるときだけ true
GoToPassword(win, tab := true) {
    if Cfg.useUia {
        try if (el := Uia.First(Uia.FromWindow(win), Uia.IS_PASSWORD, "true")) {
            Uia.Focus(el), Sleep(100)
            if Uia.Flag(el, Uia.HAS_FOCUS)
                return true
        }
    }
    if tab
        Press(win, "{Tab}"), Sleep(150)
    ; 何か読めたら普通の欄。移る先がなくて ID 欄に留まったときも、ここで止まる
    if ReadField(win) != "" {
        Press(win, "{End}")
        return false
    }
    ; 空なら、無害な1文字を打って読み戻す。読めたら普通の欄なので、パスワードは入れない
    A_Clipboard := ""
    Press(win, "{Text}x"), Sleep(80)
    text := ReadField(win)
    Press(win, text = "" || text == "x" ? "{Backspace}" : "{Right}")
    Sleep(50)
    return text = ""
}

FocusIdField(win) {
    try {
        root := Uia.FromWindow(win), id := 0
        if !Uia.First(root, Uia.IS_PASSWORD, "true")
            return
        for el in Uia.All(root, Uia.BY_TYPE, Uia.EDIT) {
            if Uia.Flag(el, Uia.IS_PASSWORD)
                break
            if Uia.ClassName(el) != "OmniboxViewViews" && Uia.AutomationId(el) != "urlbar-input"
                id := el
        }
        if id
            Uia.Focus(id), Sleep(100)
    }
}

ReadField(win) {
    A_Clipboard := ""
    Press(win, "^a"), Sleep(60), Press(win, "^c")
    return ClipWait(0.4) ? RTrim(A_Clipboard, "`r`n") : ""
}

; 窓が前面にあるときだけキーを送る
Press(win, keys) {
    if !WinActive(win)
        throw Error("別の窓が前面に来たので、入力を中断しました")
    SendEvent(keys)
}
