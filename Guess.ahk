; 呼び出し元の窓から、GPM で検索する語を決める。わからないときは空文字を返す。

GuessTerm(hwnd, services) {
    try exe := WinGetProcessName(hwnd)
    catch
        return ""
    key := StrLower(exe)
    if services.Has(key)
        return services[key]
    if key ~= "^(chrome|msedge|brave|vivaldi|firefox)\.exe$"
        return TermFromBrowser(hwnd)
    ; 窓の持ち主が実際のアプリではないもの、サービスに結びつかないもの
    if key ~= "^(explorer|applicationframehost|windowsterminal|openconsole|conhost|cmd|powershell|pwsh|mintty|java|javaw|python|pythonw|notepad|autohotkey\w*|searchhost|startmenuexperiencehost|shellexperiencehost)\.exe$"
        return ""
    return TermFromExe(exe)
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

TermFromBrowser(hwnd) {
    address := ""
    try {
        root := Uia.FromWindow(hwnd)
        bar := Uia.First(root, Uia.BY_CLASS, "OmniboxViewViews")
        if !bar
            bar := Uia.First(root, Uia.BY_ID, "urlbar-input")
        if bar
            address := Uia.GetValue(bar)
    }
    return TermFromAddress(address)
}

; https://accounts.google.com/x → google、www.amazon.co.jp → amazon
TermFromAddress(address) {
    if !RegExMatch(address, "i)^(?:https?://)?([a-z0-9\-]+(?:\.[a-z0-9\-]+)+)(?::\d+)?(?:[/?#]|$)", &m)
        return ""
    host := StrLower(m[1])
    if host ~= "^[\d.]+$"
        return host
    parts := StrSplit(host, ".")
    n := parts.Length
    if n >= 3 && StrLen(parts[n]) = 2 && parts[n - 1] ~= "^(co|com|ne|or|ac|go|gr|ed|lg|ad|net|org|gov|edu)$"
        return parts[n - 2]
    return parts[n - 1]
}
