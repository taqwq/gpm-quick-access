; 使い方: run.ahk --unit|--ui|--search 結果ファイル（tests\run.ps1 から呼ぶ）
; 偽の GPM の画面（別に立てた空の Chrome）で、開く→検索→コピー→貼り付け→消去までを確かめる。
#Requires AutoHotkey v2.0 64-bit
#SingleInstance Off
#Include ..\Uia.ahk
#Include ..\Guess.ahk
results := "", failed := 0
OnError(Fatal)
Fatal(e, *) {
    FileAppend(results "ERROR " e.Message " " e.File ":" e.Line "`n", A_Args[2], "UTF-8")
    ExitApp(99)
}
Check(name, got, want) {
    global results, failed
    ok := got == want
    failed += !ok
    results .= (ok ? "ok   " : "FAIL ") name (ok ? "" : "  got=[" got "] want=[" want "]") "`n"
}
if A_Args[1] = "--unit" {
for pair in [["EpicGamesLauncher.exe", "epicgames"], ["RobloxPlayerBeta.exe", "roblox"], ["steamwebhelper.exe", "steam"], ["Riot Client.exe", "riot"], ["Discord.exe", "discord"], ["osu!.exe", "osu"], ["Battle.net.exe", "battle.net"], ["Zoom.exe", "zoom"]]
    Check(pair[1], TermFromExe(pair[1]), pair[2])
for pair in [["https://accounts.google.com/v3/x?y=z", "google"], ["www.amazon.co.jp/ap/signin", "amazon"], ["github.com", "github"], ["localhost:3000", ""], ["how to a.b c", ""], ["chrome://settings", ""], ["192.168.1.1/login", "192.168.1.1"], ["", ""]]
    Check("address " pair[1], TermFromAddress(pair[1]), pair[2])
    FileAppend(results, A_Args[2], "UTF-8")
    ExitApp(failed)
}
; 使っている人の操作と混ざらないよう、3秒手が止まるまで待つ
if !WaitFor(() => A_TimeIdle > 3000, 25000) {
    FileAppend("ABORT PC を操作中なので始めなかった`n", A_Args[2], "UTF-8")
    ExitApp(98)
}
SetTitleMatchMode(2)
SendLevel(1)
target := Gui(, "GPM-TEST-TARGET")
box := target.AddEdit("w300")
target.Show()
WinWaitActive(target.Hwnd, , 3)
box.Focus()
; 別の窓を2つ。blank は 32bit 版の AutoHotkey で出し、設定に無いアプリ（検索語なし）として扱わせる
target2 := Gui(, "GPM-TEST-TARGET2"), target2.AddEdit("w300"), target2.Show("x50 y50 NoActivate")
Run('"' StrReplace(A_AhkPath, "64.exe", "32.exe") '" "' A_ScriptDir '\blank.ahk" ' ProcessExist())
blank := {Hwnd: WinWait("GPM-TEST-BLANK", , 5)}
WinActivate(target.Hwnd), WinWaitActive(target.Hwnd, , 2)
Address() => Uia.GetValue(Uia.First(Uia.FromWindow(GetMock()), Uia.BY_CLASS, "OmniboxViewViews"))
Press0(g) {
    Guard()
    if g is Gui
        g.Show()
    WinActivate(g.Hwnd)
    if !WinWaitActive(g.Hwnd, , 2)
        throw Error("テストの窓を前面に出せない: " WinGetTitle(g.Hwnd) " 前面=[" (WinExist("A") ? WinGetTitle("A") " " WinGetProcessName("A") : "なし") "] 表示=" (WinGetStyle(g.Hwnd) & 0x10000000 ? 1 : 0) " 最小化=" WinGetMinMax(g.Hwnd))
    Press()
}
GetMock() => WinExist("GPM-MOCK-WINDOW ahk_class Chrome_WidgetWin_1")
Press() {
    Guard()
    Send("^+{Space}")
}
; テスト用の2つの窓以外が前面なら、そこには何も送らずに中断する
Guard() {
    if !WaitFor(() => WinActive("GPM-TEST-") || (GetMock() && WinActive(GetMock())), 1500)
        throw Error("別の窓が前面に来たので中断: " WinGetProcessName("A"))
}
ClickCopy() {
    Guard()
    Uia.Invoke(Uia.First(Uia.FromWindow(GetMock()), Uia.BY_NAME, "パスワードをコピー"))
}
WaitFor(fn, ms := 12000) {
    end := A_TickCount + ms
    while A_TickCount < end {
        try if fn()
            return true
        Sleep(50)
    }
    return false
}
SearchValue() {
    for el in Uia.All(Uia.FromWindow(GetMock()), Uia.BY_TYPE, Uia.EDIT)
        if Uia.ClassName(el) != "OmniboxViewViews"
            return Uia.GetValue(el)
}
try {
  if A_Args[1] = "--ui" {
    Press()
    Check("起動して前面に出る", WaitFor(() => GetMock() && WinActive(GetMock())), true)
    Sleep(1500)
    Check("検索欄に入る", WaitFor(() => SearchValue() = "testservice", 3000), true)
    results .= "     検索欄の値 [" SearchValue() "]`n"
    Check("ページ側に入力が伝わる", WaitFor(() => Uia.First(Uia.FromWindow(GetMock()), Uia.BY_NAME, "echo:testservice") != 0, 3000), true)
    Sleep(500), Press()
    Check("もう一度で最小化", WaitFor(() => WinGetMinMax(GetMock()) = -1, 3000), true)
    Check("元の窓に戻る", WaitFor(() => WinActive(target.Hwnd), 3000), true)
    Sleep(300), Press()
    Check("最小化から戻る", WaitFor(() => WinActive(GetMock()), 3000), true)
    Sleep(800)
    ClickCopy()
    copied := A_TickCount
    Check("自動で貼り付く", WaitFor(() => box.Value = "dummy-secret-123", 5000), true)
    Check("GPM が最小化される", WinGetMinMax(GetMock()), -1)
    Check("貼り付け直後はまだ残る", A_Clipboard, "dummy-secret-123")
    Check("クリップボードが消える", WaitFor(() => A_Clipboard = "", 6000), true)
    results .= "     消えるまで " A_TickCount - copied " ms`n"
    ; 2回目: 消去を取り消す
    box.Value := "", WinActivate(target.Hwnd), WinWaitActive(target.Hwnd, , 2), box.Focus()
    Press(), WaitFor(() => WinActive(GetMock()), 3000), Sleep(800)
    ClickCopy()
    Check("2回目も貼り付く", WaitFor(() => box.Value = "dummy-secret-123", 5000), true)
    Sleep(200), Send("^+{Backspace}"), Sleep(4000)
    Check("消去を取り消せる", A_Clipboard, "dummy-secret-123")
    ; ほかのものをコピーしたら消さない
    Press(), WaitFor(() => WinActive(GetMock()), 3000), Sleep(800)
    ClickCopy()
    Sleep(1500), A_Clipboard := "other", Sleep(3500)
    Check("あとからのコピーは消さない", A_Clipboard, "other")
  } else {
    Press(), WaitFor(() => GetMock() && WinActive(GetMock()), 12000), Sleep(1500)
    Press(), WaitFor(() => WinActive(target.Hwnd), 3000)
    ; 項目を開いたままにして、別の窓から呼ぶ。検索語あり・なしの両方で一覧に戻ること
    for want in ["testservice", ""] {
        other := want = "" ? blank : target2
        Press0(target), WaitFor(() => WinActive(GetMock()), 3000), Sleep(600), Guard()
        Uia.Invoke(Uia.First(Uia.FromWindow(GetMock()), Uia.BY_NAME, "項目を開く"))
        Check("項目の画面になる", WaitFor(() => InStr(Address(), "/example"), 2000), true)
        ; ツールが元の窓に戻し終えるのを待ってから、別の窓に切り替える
        Press(), WaitFor(() => WinActive(target.Hwnd), 3000), Sleep(500)
        Press0(other)
        label := want = "" ? "（検索語なし）" : "（検索語あり）"
        Check("別の窓から呼ぶと一覧に戻る" label, WaitFor(() => WinActive(GetMock()) && !InStr(Address(), "/example"), 5000), true)
        Check("検索欄が正しい" label, WaitFor(() => SearchValue() == want, 3000), true)
        Sleep(600), Press(), WaitFor(() => !WinActive(GetMock()), 3000), Sleep(500)
    }
  }
} catch as e {
    failed += 1, results .= "ERROR " e.Message " (手が止まっていた時間 " A_TimeIdle " ms)`n" e.Stack "`n"
}
FileAppend(results, A_Args[2], "UTF-8")
try WinClose(GetMock())
ExitApp(failed)
