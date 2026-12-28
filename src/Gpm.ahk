; GPM の窓と画面の部品を扱う。検索や読み取りは、窓が後ろにあっても動く。
; 部品は id で探す。id は表示の言語に左右されない（tests/real-gpm.mjs で本物の画面を確かめている）

global GPM_APP_ID := "kajebgjangihfbkjfejcanhanjmmbcfd"

; ---------- 窓 ----------

FindGpm() {
    for hwnd in WinGetList("ahk_class Chrome_WidgetWin_1") {
        try {
            if (title := TitleOf(hwnd)) = "" || DllCall("GetWindow", "ptr", hwnd, "uint", 4, "ptr")
                continue
            if Cfg.testTitle != "" {
                if InStr(title, Cfg.testTitle)
                    return hwnd
            } else if WinGetProcessName(hwnd) = "chrome.exe" && IsGpmWindowId(WindowAppId(hwnd))
                return hwnd
        }
    }
    return 0
}

; 窓の題名。応答していない窓があっても待たされない聞き方をする（WinGetTitle は1つにつき最大5秒待つ）
TitleOf(hwnd) {
    text := Buffer(1024, 0)
    DllCall("InternalGetWindowText", "ptr", hwnd, "ptr", text, "int", 512)
    return StrGet(text, "UTF-16")
}

; Chrome の窓の識別名は「Chrome._crx_アプリID.データのフォルダー.プロファイル」。長い部分は中ほどが省かれる。
; 標準のプロファイルでは、アプリID のところで終わる
IsGpmWindowId(id) => id != "" && SubStr(id, -StrLen(GpmWindowId()) - 1) == "." GpmWindowId()

GpmWindowId() {
    static last := "", key := ""
    SplitPath(UserDataDir(), &folder)
    now := folder "|" ProfileDir()
    if now = key
        return last
    plain := Cfg.testUserData = "" && ProfileDir() = "Default"
    limit := plain ? 31 : 20
    short(text) => StrLen(text) <= limit ? text : SubStr(text, 1, limit // 2) SubStr(text, -((limit + 1) // 2))
    last := short("_crx_" GPM_APP_ID)
    if !plain
        last .= "." short(RegExReplace(folder, "[^A-Za-z0-9.]") "." RegExReplace(ProfileDir(), "[^A-Za-z0-9.]"))
    key := now
    return last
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

HideGpm(gpm) => Cfg.afterCopy = "close" ? WinClose(gpm) : WinMinimize(gpm)

; ---------- Chrome ----------

ChromeDir() {
    for hive in ["HKLM", "HKCU"]
        try {
            SplitPath(RegRead(hive "\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe"), , &dir)
            if FileExist(dir "\chrome.exe")
                return dir
        }
    return ""
}

UserDataDir() => Cfg.testUserData != "" ? Cfg.testUserData : EnvGet("LOCALAPPDATA") "\Google\Chrome\User Data"

; GPM がアプリとして登録されている Chrome のプロファイル（フォルダー名）。フォルダーがあるかどうかだけを見る
GpmProfiles() {
    found := []
    loop files UserDataDir() "\*", "D" {
        apps := A_LoopFileFullPath "\Web Applications\"
        if DirExist(apps "_crx_" GPM_APP_ID) || DirExist(apps "Manifest Resources\" GPM_APP_ID)
            if A_LoopFileName = "Default"
                found.InsertAt(1, A_LoopFileName)
            else
                found.Push(A_LoopFileName)
    }
    return found
}

; 設定で選んだプロファイル。選んでいないか、もう登録が無いときは、登録があるものから選ぶ
ProfileDir() {
    static cached := "", at := -10000, forSetting := ""
    if cached != "" && A_TickCount - at < 5000 && forSetting = Cfg.profile
        return cached
    found := GpmProfiles(), cached := found.Length ? found[1] : "Default"
    for name in found
        if name = Cfg.profile
            cached := name
    at := A_TickCount, forSetting := Cfg.profile
    return cached
}

IsInstalled() => Cfg.testTitle != "" || GpmProfiles().Length > 0

LaunchGpm() {
    if Cfg.testLaunch != ""
        return Run(Cfg.testLaunch)
    Run('"' ChromeDir() '\chrome_proxy.exe" --profile-directory="' ProfileDir() '" --app-id=' GPM_APP_ID
        . (Cfg.testUserData = "" ? "" : ' --user-data-dir="' Cfg.testUserData '"'))
}

; ---------- いまの画面 ----------

; アプリの窓にも隠れたアドレス欄があり、いまの画面がわかる。項目を開いていると /passwords/ の後ろに項目名が付く
PageAddress(gpm) {
    try return Uia.GetValue(Uia.First(Uia.FromWindow(gpm), Uia.BY_CLASS, "OmniboxViewViews"))
    return ""
}

OnListPage(gpm) {
    address := PageAddress(gpm)
    return address = "" ? FindCards(gpm).Length = 0 : address ~= "password-manager/passwords/?(\?.*)?$"
}

; 開いている項目の名前（steampowered.com など）
ItemName(gpm) => RegExMatch(PageAddress(gpm), "password-manager/passwords/([^?#]+)", &m) ? DecodeUrl(m[1]) : ""

DecodeUrl(text) {
    bytes := Buffer(StrLen(text) * 3 + 1, 0), n := 0, i := 1
    while i <= StrLen(text) {
        if RegExMatch(SubStr(text, i, 3), "i)^%([0-9a-f]{2})$", &m)
            NumPut("uchar", Integer("0x" m[1]), bytes, n), n += 1, i += 3
        else
            n += StrPut(SubStr(text, i, 1), bytes.Ptr + n, "UTF-8") - 1, i += 1
    }
    return StrGet(bytes, n, "UTF-8")
}

; 5分間操作しないと GPM は「タイムアウトしました」の小窓を出し、閉じるまで何も受け付けない。
; 小窓が出ている間は、ページの中のボタンが「理解しました」1つだけに見える
DismissTimeout(gpm) {
    try {
        page := Uia.First(Uia.FromWindow(gpm), Uia.BY_ID, "RootWebArea")
        buttons := page ? Uia.All(page, Uia.BY_TYPE, Uia.BUTTON) : []
        if buttons.Length = 1 && Uia.ClassName(buttons[1]) = "action-button" {
            Uia.Invoke(buttons[1]), Sleep(300)
            return true
        }
    }
    return false
}

; ---------- 検索と一覧 ----------

; 検索語を入れて、入力欄を返す。見つからなければ 0。ok には、値が入ったかどうかが入る
ApplySearch(gpm, term, &ok) {
    ok := false
    if !(box := OpenSearchBox(gpm))
        return 0
    ; 前に開いた項目の画面を残さない。欄に同じ語が残っていると、入れ直しても一覧に戻らないので、先に仮の語を入れる
    if !OnListPage(gpm) {
        SetSearch(box, "----")
        loop 30 {
            if OnListPage(gpm)
                break
            Sleep(50)
        }
        ; 一覧に戻れなければ、前に開いた項目を今回のものと取り違えるので、検索できなかったことにする
        if !OnListPage(gpm)
            return 0
        box := OpenSearchBox(gpm) || box
    }
    ok := SetSearch(box, term)
    return box
}

SearchBox(gpm) => Uia.First(Uia.FromWindow(gpm), Uia.BY_ID, "searchInput")

; 検索の入力欄を返す。窓の幅が狭いと虫めがねのボタンだけになっているので、押して入力欄を出す
OpenSearchBox(gpm) {
    deadline := A_TickCount + 6000, pressed := 0
    while A_TickCount < deadline {
        try {
            if box := SearchBox(gpm)
                return box
            if DismissTimeout(gpm)
                continue
            if A_TickCount - pressed > 1000 && (button := Uia.First(Uia.FromWindow(gpm), Uia.BY_ID, "icon"))
                Uia.Invoke(button), pressed := A_TickCount
        }
        Sleep(50)
    }
    return 0
}

SetSearch(box, text) {
    try {
        if Uia.GetValue(box) != text
            Uia.SetValue(box, text)
        ; Chrome は値を少し遅れて反映する
        loop 20 {
            if Uia.GetValue(box) = text
                return true
            Sleep(50)
        }
    }
    return false
}

; 使う人が検索欄を打ち直したかを見るためのもの。欄が無いときは空
SearchText(gpm) {
    try return Uia.GetValue(SearchBox(gpm))
    return ""
}

; 一覧に並んでいる項目。ボタンの名前は「example.com、詳細を表示」の形なので、頭の部分を項目の名前とみなす
ListRows(gpm) {
    rows := []
    for el in Uia.All(Uia.FromWindow(gpm), Uia.BY_ID, "seePasswordDetails")
        rows.Push({open: el, name: RegExReplace(Uia.Name(el), "s)\s*[、,，،].*$")})
    return rows
}

; 自動で開いてよい項目。決め手がなければ 0（使う人に選んでもらう）
PickRow(rows, guess) {
    if rows.Length = 1 && guess.sure && NameMatches(rows[1].name, guess.term)
        return rows[1]
    found := 0
    if guess.set
        for row in rows
            if row.name = guess.term {
                if found
                    return 0
                found := row
            }
    return found
}

; ---------- 項目の画面 ----------

; アカウントの組。user（ユーザー名のコピー）は、ユーザー名が空だと無いこともある。
; id は画面に出ているユーザー名、sites は保存されているサイト。パスワードの欄は読まない
FindCards(gpm) {
    cards := [], user := 0, last := 0, id := "", sites := []
    for el in Uia.AllOf(Uia.FromWindow(gpm), Uia.BUTTON, Uia.EDIT, Uia.LINK)
        switch Uia.AutomationId(el), true {
            case "input": last := el
            case "copyButton": user := el, id := last ? Uia.GetValue(last) : ""
            case "copyPasswordButton":
                cards.Push({user: user, password: el, id: id, sites: sites}), user := 0, last := 0, id := "", sites := []
            case "editButton", "deleteButton": user := 0, last := 0, id := "", sites := []
            default:
                ; スマホのアプリとして保存されたものは、配布元のページへのリンクになっている
                if Uia.ClassName(el) = "site-link" && !InStr(address := Uia.GetValue(el), "//play.google.com/store/apps/")
                    && (host := HostOf(RegExReplace(address, "i)^http:", "https:"))) != ""
                    sites.Push(host)
        }
    return cards
}
