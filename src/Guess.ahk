; 呼び出し元の窓から、GPM で検索する語を決める。

IsBrowser(exe) => exe ~= "i)^(chrome|msedge|brave|vivaldi|opera|firefox|arc)\.exe$"

; いろいろなアプリを動かす土台など、実行ファイル名がサービスに結びつかないもの
IsHost(exe) => exe ~= "i)^(explorer|applicationframehost|windowsterminal|openconsole|conhost|cmd|powershell|pwsh|mintty|java|javaw|python|pythonw|notepad|autohotkey\w*|searchhost|startmenuexperiencehost|shellexperiencehost)\.exe$"

; ストアアプリの窓は共通の土台が持っているので、中身を動かしている実行ファイルを返す
AppExe(hwnd) {
    try exe := WinGetProcessName(hwnd)
    catch
        return ""
    if exe != "ApplicationFrameHost.exe"
        return exe
    try for ctrl in WinGetControlsHwnd(hwnd) {
        DllCall("GetWindowThreadProcessId", "ptr", ctrl, "uint*", &pid := 0)
        if pid && pid != WinGetPID(hwnd)
            return ProcessGetName(pid)
    }
    return exe
}

; 検索する語の候補を、有力な順に返す。sure は、使う人が決めた語か、実行ファイル名そのものから決めた語か。
; sure でない語で見つかった項目は、自動では開かない
GuessTerms(hwnd, services) {
    if (exe := AppExe(hwnd)) = ""
        return []
    if services.Has(key := StrLower(exe))
        return [{term: services[key], set: true, sure: true}]
    if IsBrowser(exe) {
        term := TermFromAddress(BrowserAddress(hwnd))
        return term = "" ? [] : [{term: term, set: false, sure: true}]
    }
    if IsHost(exe)
        return []
    terms := [], seen := Map()
    add(term, sure) {
        if StrLen(term) > 2 && !seen.Has(term)
            seen[term] := 1, terms.Push({term: term, set: false, sure: sure})
    }
    add(TermFromExe(exe), true)
    try if exe = WinGetProcessName(hwnd) {
        info := FileInfo(ProcessGetPath(WinGetPID(hwnd)))
        add(TermFromCompany(info.company), false), add(TermFromProduct(info.product), false)
    }
    return terms
}

; 見つかった項目が、推定した語のサービスとみなせるか。
; GPM の検索は途中の一致やユーザー名の一致も拾うので、1件だけでも別のサービスのことがある
; whole なら、語が区切りまで丸ごと一致したときだけ（line で linear.app を選ばない）
NameMatches(name, term, whole := false) {
    if name = term
        return true
    ; 名前の区切り（. や空白など）の直後から一致するものだけを認める。短い語は、いつも丸ごと一致したときだけ
    edge := whole || StrLen(term) < 4 ? "(?![a-z0-9\-])" : ""
    return RegExMatch(name, "i)(^|[^a-z0-9\-])\Q" StrReplace(term, "\E") "\E" edge) > 0
}

; ページと、保存されているサイトが同じか。親子のドメインまでを同じとみなす
SameSite(page, saved) {
    page := RegExReplace(StrLower(page), "^www\."), saved := RegExReplace(StrLower(saved), "^www\.")
    if page = "" || !InStr(saved, ".") || !InStr(page, ".")
        return false
    return page = saved || SubStr(page, -StrLen(saved) - 1) = "." saved || SubStr(saved, -StrLen(page) - 1) = "." page
}

HostOf(address) => RegExMatch(address, "i)^(?:https://)?([a-z0-9\-]+(?:\.[a-z0-9\-]+)+)(?::\d+)?(?:[/?#]|$)", &m) ? StrLower(m[1]) : ""

; アドレス欄の中身。ページの中にアドレス欄のふりをした部品があっても、それは読まない
BrowserAddress(hwnd) {
    try {
        root := Uia.FromWindow(hwnd)
        if (bar := Uia.First(root, Uia.BY_CLASS, "OmniboxViewViews") || Uia.First(root, Uia.BY_ID, "urlbar-input")) && !Uia.InPage(bar)
            return Uia.GetValue(bar)
    }
    return ""
}

; 実行ファイルに書かれている会社名と製品名
FileInfo(path) {
    out := {company: "", product: ""}
    size := DllCall("version\GetFileVersionInfoSize", "str", path, "ptr", 0, "uint")
    if !size
        return out
    data := Buffer(size)
    if !DllCall("version\GetFileVersionInfo", "str", path, "uint", 0, "uint", size, "ptr", data)
        || !DllCall("version\VerQueryValue", "ptr", data, "str", "\VarFileInfo\Translation", "ptr*", &p := 0, "uint*", &len := 0) || len < 4
        return out
    base := Format("\StringFileInfo\{:04x}{:04x}\", NumGet(p, 0, "ushort"), NumGet(p, 2, "ushort"))
    for key, name in Map("company", "CompanyName", "product", "ProductName")
        if DllCall("version\VerQueryValue", "ptr", data, "str", base name, "ptr*", &p := 0, "uint*", &len := 0) && len
            out.%key% := StrGet(p, "UTF-16")
    return out
}

; Riot Games, Inc. → riot、Valve Corporation → valve
TermFromCompany(name) => RegExMatch(name, "i)^(?:the\s+)?([a-z0-9][a-z0-9\-]{2,})", &m) ? StrLower(m[1]) : ""

; League of Legends (TM) Client → leagueoflegends
TermFromProduct(name) {
    name := RegExReplace(name, "i)\((tm|r|c)\)|[™®©]")
    name := RegExReplace(name, "i)\s+(launcher|client|app|desktop|for windows|beta|update|installer)\b.*$")
    return name ~= "[^\x00-\x7F]" ? Trim(name) : StrLower(RegExReplace(name, "[^A-Za-z0-9]"))
}

; EpicGamesLauncher.exe → epicgames、RobloxPlayerBeta.exe → roblox
TermFromExe(exe) {
    name := RegExReplace(exe, "i)\.exe$")
    loop {
        shorter := RegExReplace(name, "i)[\s_\-.]*(launcher|client|ux|desktop|webhelper|helper|player|studio|beta|service|updater|app|x64|x86|win64|64|32)$")
        if shorter = name || StrLen(shorter) < 3
            break
        name := shorter
    }
    return StrLower(Trim(name, " _-.!"))
}

; https://accounts.google.com/x → google、www.amazon.co.jp → amazon
TermFromAddress(address) {
    if (host := HostOf(address)) = ""
        return ""
    if host ~= "^[\d.]+$"
        return host
    parts := StrSplit(host, ".")
    n := parts.Length
    if n >= 3 && StrLen(parts[n]) = 2 && parts[n - 1] ~= "^(co|com|ne|or|ac|go|gr|ed|lg|ad|net|org|gov|edu)$"
        return parts[n - 2]
    return parts[n - 1]
}
