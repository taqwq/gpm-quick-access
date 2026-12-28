; 設定の読み書き。設定ファイルが無ければ、ここにある初期値で動く。

; 実行ファイル名からサービス名を決められないアプリの初期値。設定ファイルの [Services] が優先
global DEFAULT_SERVICES := Map("leagueclientux.exe", "riot", "leagueclient.exe", "riot", "valorant-win64-shipping.exe", "riot"
    , "hyp.exe", "hoyo", "genshinimpact.exe", "hoyo", "yuanshen.exe", "hoyo", "line.exe", "line.me", "lghub.exe", "logi"
    , "googledrivefs.exe", "google", "outlook.exe", "live.com", "winword.exe", "live.com", "excel.exe", "live.com"
    , "powerpnt.exe", "live.com", "onedrive.exe", "live.com", "prismlauncher.exe", "live.com")

; 隣に config.ini があればそれを使う（持ち運び用）。無ければ、実行ファイル版は利用者ごとのフォルダーに置く
ConfigPath() {
    beside := A_ScriptDir "\config.ini"
    return !A_IsCompiled || FileExist(beside) ? beside : A_AppData "\GpmQuickAccess\config.ini"
}

ReadIni(path) {
    raw := Map("general", Map(), "services", Map()), section := "general"
    if FileExist(path)
        loop parse FileRead(path, "UTF-8"), "`n", "`r" {
            line := Trim(A_LoopField, " `t" Chr(0xFEFF))
            if line = "" || SubStr(line, 1, 1) = ";"
                continue
            if RegExMatch(line, "^\[(.+)\]$", &m) {
                section := StrLower(m[1])
                if !raw.Has(section)
                    raw[section] := Map()
            } else if pos := InStr(line, "=")
                raw[section][StrLower(Trim(SubStr(line, 1, pos - 1)))] := Trim(SubStr(line, pos + 1))
        }
    return raw
}

LoadConfig(path) {
    raw := ReadIni(path), g := raw["general"]
    get(name, default) => g.Has(name) && g[name] != "" ? g[name] : default
    ; TestXxx は動作試験のためのもの。環境変数を付けて起動したときだけ効く
    test(name) => EnvGet("GPMQA_TEST") = "1" ? get(name, "") : ""
    number(name, default, low, high) => IsNumber(v := get(name, default)) ? Min(Max(v, low), high) : default
    c := {path: path, exists: FileExist(path) != ""}
    c.services := Map()
    for exe, term in DEFAULT_SERVICES
        c.services[exe] := term
    for exe, term in raw["services"]
        c.services[exe] := term
    ; 値を空にした行は、初期値を打ち消して、実行ファイル名から決めさせるためのもの
    for exe, term in c.services.Clone()
        if term = ""
            c.services.Delete(exe)
    c.hotkey := get("hotkey", "^+Space")
    c.keepKey := get("keepkey", "^+Backspace")
    c.keepLabel := KeyLabel(c.keepKey), c.hotkeyLabel := KeyLabel(c.hotkey)
    c.autoFill := get("autofill", "1") = "1"
    c.probe := get("probeunknownfield", "1") = "1"
    c.learn := get("learn", "1") = "1"
    c.hideWindow := get("hidewindow", "1") = "1"
    c.useUia := test("testnouia") != "1"
    c.clearMs := Round(number("clearseconds", 10, 1, 600) * 1000)
    c.sessionMs := Round(number("sessionminutes", 3, 0.1, 60) * 60000)
    c.pasteDelay := Round(number("pastedelayms", 150, 0, 5000))
    c.afterCopy := StrLower(get("aftercopy", "minimize"))
    c.language := StrLower(get("language", "auto"))
    c.profile := get("profile", "")
    c.debug := get("debug", "0") = "1"
    c.testTitle := test("testtitle"), c.testLaunch := test("testlaunch"), c.testUserData := test("testuserdata")
    return c
}

; 1項目だけを書き換える。ほかの行や、使う人が書いたメモはそのまま残す。value を省くと、その行を消す
SaveSetting(path, section, key, value?) {
    text := FileExist(path) ? RTrim(FileRead(path, "UTF-8"), "`r`n") : NewConfigText()
    out := "", here := false, done := !IsSet(value)
    loop parse text, "`n", "`r" {
        line := A_LoopField
        if RegExMatch(line, "^\s*\[(.+)\]\s*$", &m) {
            if here && !done
                out := RTrim(out, "`n") "`n" key "=" value "`n`n", done := true
            here := m[1] = section
        } else if here && RegExMatch(line, "^\s*([^;=][^=]*?)\s*=", &m) && m[1] = key {
            if IsSet(value) && !done
                out .= key "=" value "`n", done := true
            continue
        }
        out .= line "`n"
    }
    if !done
        out .= (here ? "" : "`n[" section "]`n") key "=" value "`n"
    SplitPath(path, , &dir)
    if dir != ""
        DirCreate(dir)
    ; 途中で止まっても元のファイルが壊れないよう、別のファイルに書いてから置き換える
    temp := path ".new"
    try FileDelete(temp)
    FileAppend(out, temp, "UTF-8")
    FileMove(temp, path, true)
}

NewConfigText() => "[General]`n[Services]`n"

KeyLabel(key) {
    label := "", rest := key
    while RegExMatch(rest, "^([\^+!#])(.+)$", &m)
        label .= Map("^", "Ctrl+", "+", "Shift+", "!", "Alt+", "#", "Win+")[m[1]], rest := m[2]
    return label (StrLen(rest) = 1 ? StrUpper(rest) : rest)
}
