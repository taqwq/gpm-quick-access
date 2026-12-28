; 窓を使わない試験。使い方: unit.ahk 結果ファイル
#Include lib.ahk
#Include ..\src\Strings.ahk
#Include ..\src\Config.ahk
#Include ..\src\Clip.ahk
#Include ..\src\Guess.ahk
#Include ..\src\Gpm.ahk
#Include ..\src\Fill.ahk
#Include ..\src\Log.ahk
#Include ..\src\Ui.ahk
global APP_NAME := "test", APP_VERSION := "0", S := {}
Toggle() => 0
OpenWindow() => 0
ApplyConfig() => 0
RegisterHotkey(key := "") => true

dir := A_Temp "\gpm-quick-access-unit-" A_TickCount, DirCreate(dir)
OnExit((*) => (DirDelete(dir, true), 0))
ini := dir "\config.ini"
global Cfg := LoadConfig(ini)

for exe, want in Map("EpicGamesLauncher.exe", "epicgames", "RobloxPlayerBeta.exe", "roblox", "steamwebhelper.exe", "steam", "Riot Client.exe", "riot", "Discord.exe", "discord", "osu!.exe", "osu", "Battle.net.exe", "battle.net", "Zoom.exe", "zoom")
    Check(exe, TermFromExe(exe), want)
for address, want in Map("https://accounts.google.com/v3/x?y=z", "google", "www.amazon.co.jp/ap/signin", "amazon", "github.com", "github", "localhost:3000", "", "how to a.b c", "", "chrome://settings", "", "192.168.1.1/login", "192.168.1.1", "", "", "http://github.com/login", "")
    Check("address " address, TermFromAddress(address), want)
Check("会社名", TermFromCompany("Riot Games, Inc."), "riot")
Check("会社名 The", TermFromCompany("The Example Company"), "example")
Check("製品名", TermFromProduct("League of Legends (TM) Client"), "leagueoflegends")
Check("製品名は日本語のまま", TermFromProduct("楽天ペイ"), "楽天ペイ")
info := FileInfo(A_WinDir "\System32\notepad.exe")
Check("実行ファイルの会社名を読む", TermFromCompany(info.company), "microsoft")

for c in [["steampowered.com", "steam", 1], ["epicgames.com", "epicgames", 1], ["apple.com", "app", 0], ["app.example.com", "app", 1], ["mysteam.com", "steam", 0], ["Netflix", "netflix", 1], ["live.com", "live.com", 1], ["example.org", "steam", 0], ["battle.net", "battle.net", 1], ["battlexnet.com", "battle.net", 0]]
    Check("名前の一致 " c[1] " / " c[2], NameMatches(c[1], c[2]) ? 1 : 0, c[3])
for c in [["accounts.google.com", "accounts.google.com", 1], ["www.amazon.co.jp", "amazon.co.jp", 1], ["login.example.com", "example.com", 1], ["example.com", "login.example.com", 1], ["google.evil.com", "google.com", 0], ["evilgoogle.com", "google.com", 0], ["google.tk", "google.com", 0], ["google.com.evil.net", "google.com", 0], ["a.github.io", "b.github.io", 0], ["", "google.com", 0], ["google.com", "", 0], ["foo.com", "com", 0], ["a.co.jp", "b.co.jp", 0], ["ACCOUNTS.Google.com", "accounts.google.com", 1]]
    Check("サイトの一致 " c[1] " / " c[2], SameSite(c[1], c[2]) ? 1 : 0, c[3])

row(name) => {name: name, open: 0}
pick(names, term, set, sure) {
    rows := []
    for name in names
        rows.Push(row(name))
    found := PickRow(rows, {term: term, set: set, sure: sure})
    return found ? found.name : ""
}
for c in [["steampowered.com", "steam", 0], ["linear.app", "line", 0], ["not-steam.com", "steam", 0], ["steam-fake.com", "steam", 0], ["epicgames.com", "epicgames", 1], ["accounts.google.com", "google", 1]]
    Check("丸ごとの一致 " c[1] " / " c[2], NameMatches(c[1], c[2], true) ? 1 : 0, c[3])
Check("1件で名前が丸ごと合えば開く", pick(["discord.com"], "discord", false, true), "discord.com")
Check("1件でも途中までの一致なら開かない", pick(["linear.app"], "line", false, true), "")
Check("1件でも名前が違えば開かない", pick(["example.org"], "steam", false, true), "")
Check("会社名で見つけた1件は開かない", pick(["riotgames.com"], "riot", false, false), "")
Check("決まった語なら途中までの一致でも1件で開く", pick(["riotgames.com"], "riot", true, true), "riotgames.com")
Check("決まった語でも、ユーザー名だけで見つかったものは開かない", pick(["example.org"], "riot", true, true), "")
Check("2件なら開かない", pick(["a.com", "steam.com"], "steam", false, true), "")
Check("覚えた名前と同じものが1つなら開く", pick(["live.com", "xlive.com"], "live.com", true, true), "live.com")

; Chrome の窓の識別名
Check("標準のプロファイル", GpmWindowId(), "_crx_kajebgjangfejcanhanjmmbcfd")
Check("標準の窓だと分かる", IsGpmWindowId("Chrome._crx_kajebgjangfejcanhanjmmbcfd"), 1)
Check("ふつうの Chrome の窓は違う", IsGpmWindowId("Chrome"), 0)
Check("別のアプリの窓は違う", IsGpmWindowId("Chrome._crx_aghbiahbpaijignceidepookljebhfak"), 0)
Cfg.testUserData := "C:\x\real-gpm-ja"
Check("データの場所が違うとき", GpmWindowId(), "_crx_kajebhanjmmbcfd.realgpmja.Default")
Cfg.testUserData := dir "\User Data"
DirCreate(dir "\User Data\Profile 2\Web Applications\_crx_" GPM_APP_ID), DirCreate(dir "\User Data\Default")
Cfg.profile := "none"
Check("登録のあるプロファイルを選ぶ", ProfileDir(), "Profile 2")
Check("プロファイルが違うとき", GpmWindowId(), "_crx_kajebhanjmmbcfd.UserData.Profile2")
Cfg.testUserData := ""

Check("項目名の読み替え", DecodeUrl("a%E3%81%82b%20c.com"), "aあb c.com")
Check("キーの表示", KeyLabel("^+Space"), "Ctrl+Shift+Space")
Check("キーの表示 記号", KeyLabel("!#k"), "Alt+Win+K")

; 設定ファイル
Check("初期値", Cfg.hotkey Cfg.debug Cfg.clearMs, "^+Space010000")
FileAppend("; メモ`n[General]`n; 説明`nHotkey=^!p`nDebug=0`n`n[Services]`nfoo.exe=foo`n; 終わりのメモ`n", ini, "UTF-8")
SaveSetting(ini, "General", "Debug", "1"), SaveSetting(ini, "General", "ClearSeconds", "20"), SaveSetting(ini, "Services", "bar.exe", "bar"), SaveSetting(ini, "Services", "foo.exe")
Check("書き換えてもほかの行は残る", FileRead(ini, "UTF-8"), "; メモ`n[General]`n; 説明`nHotkey=^!p`nDebug=1`nClearSeconds=20`n`n[Services]`n; 終わりのメモ`nbar.exe=bar`n")
global Cfg := LoadConfig(ini)
Check("読み直せる", Cfg.hotkey Cfg.debug Cfg.clearMs Cfg.services["bar.exe"], "^!p120000bar")
Check("初期値の語も使える", Cfg.services["line.exe"], "line.me")
changed := Cfg.services.Clone(), changed.Delete("line.exe"), changed.Delete("bar.exe"), changed["new.exe"] := "n"
SaveServices(changed), Cfg := LoadConfig(ini)
Check("検索語を消せる", Cfg.services.Has("line.exe") || Cfg.services.Has("bar.exe") ? 1 : 0, 0)
Check("検索語を足せる", Cfg.services["new.exe"], "n")
SaveSetting(dir "\none\new.ini", "Services", "a.exe", "b")
Check("無いファイルにも書ける", LoadConfig(dir "\none\new.ini").services["a.exe"], "b")
FileAppend("[General]`nTestTitle=x`nClearSeconds=abc`n", dir "\t.ini", "UTF-8"), EnvSet("GPMQA_TEST", "")
c := LoadConfig(dir "\t.ini")
Check("試験用の項目は、ふだんは効かない", c.testTitle, "")
Check("おかしな値は初期値に戻す", c.clearMs, 10000)

; 文
for key, ja in STRINGS["ja"] {
    en := STRINGS["en"][key]
    loop 2
        if !InStr(ja, "{" A_Index "}") != !InStr(en, "{" A_Index "}") || en = "" || ja = ""
            Check("日本語と英語で同じ値を使う: " key, false)
}
for name in ["GpmQuickAccess.ahk", "src\Ui.ahk", "src\Fill.ahk", "src\Clip.ahk", "src\Gpm.ahk", "src\Config.ahk"] {
    code := FileRead(A_ScriptDir "\..\" name, "UTF-8"), at := 1
    while at := RegExMatch(code, 'Msg\("(\w+)"', &m, at) {
        at += m.Len
        if !STRINGS["ja"].Has(m[1])
            Check("文がある: " m[1], false)
    }
}
Check("文の数", STRINGS["ja"].Count, STRINGS["en"].Count)
Check("版の番号が変更履歴にある", InStr(FileRead(A_ScriptDir "\..\CHANGELOG.md", "UTF-8"), "## " (RegExMatch(FileRead(A_ScriptDir "\..\GpmQuickAccess.ahk", "UTF-8"), 'APP_VERSION := "(.+?)"', &m) ? m[1] : "?")) > 0)
Finish()
