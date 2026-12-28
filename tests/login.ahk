; 偽のログイン画面に、ID とパスワードがまとめて入るかを確かめる。使い方: login.ahk 結果ファイル（tests\run.ps1 から呼ぶ）
#SingleInstance Off
#Include ..\Uia.ahk
SetTitleMatchMode(2)
SendLevel(1)
results := "", failed := 0
Finish(code) {
    FileAppend(results, A_Args[1], "UTF-8")
    try WinClose(GetMock())
    ExitApp(code)
}
OnError(Fatal)
Fatal(e, *) {
    global results .= "ERROR " e.Message " (手が止まっていた時間 " A_TimeIdle " ms)`n" e.Stack "`n"
    Finish(99)
}
Check(name, got, want) {
    global results, failed
    ok := got == want
    failed += !ok, results .= (ok ? "ok   " : "FAIL ") name (ok ? "" : "  got=[" got "] want=[" want "]") "`n"
}
WaitFor(fn, ms) {
    end := A_TickCount + ms
    while A_TickCount < end {
        try if fn()
            return true
        Sleep(50)
    }
    return false
}
GetMock() => WinExist("GPM-MOCK-WINDOW ahk_class Chrome_WidgetWin_1")
Window(name, fields) {
    g := Gui(, "GPM-TEST-" name), g.edits := []
    for opt in fields
        g.edits.Push(g.AddEdit("w300 " opt))
    return g
}
; g の最初の欄を選んでホットキーを押す
Call(g, field := 1) {
    g.Show(), WinActivate(g.Hwnd)
    if !WinWaitActive(g.Hwnd, , 2)
        throw Error("別の窓が前面に来たので中断: " WinGetProcessName("A"))
    g.edits[field].Focus(), Sleep(100)
    Send("^+{Space}")
}
; 前面の窓がテスト用以外に変わったら、人の操作の直後かどうかと一緒に記録する
InstallKeybdHook(), InstallMouseHook()
SetTimer(WatchFront, 50)
WatchFront() {
    static last := ""
    global results
    try front := WinActive("GPM-") ? "" : WinGetProcessName("A")
    catch
        return
    if front != last && front != ""
        results .= "     前面が " front " に変わった（人の操作から " A_TimeIdlePhysical " ms）`n"
    last := front
}
if !WaitFor(() => A_TimeIdle > 3000, 20000) {
    results := "ABORT PC を操作中なので始めなかった`n"
    Finish(98)
}

a := Window("LOGIN", ["", "Password"])
Call(a)
Check("ID が入る", WaitFor(() => a.edits[1].Value == "dummy-user", 12000), true)
Check("パスワードが入る", WaitFor(() => a.edits[2].Value == "dummy-secret-123", 6000), true)
Check("元の窓に戻っている", WaitFor(() => WinActive(a.Hwnd), 2000), true)
Check("クリップボードが消える", WaitFor(() => A_Clipboard = "", 5000), true)
a.Hide()

b := Window("PLAIN", ["", ""])
Call(b)
Check("次が普通の欄でも ID は入る", WaitFor(() => b.edits[1].Value == "dummy-user", 8000), true)
Sleep(2500)
Check("普通の欄にはパスワードを入れない", b.edits[2].Value, "")
b.Hide()

c := Window("FILLED", ["", "Password"])
c.edits[1].Value := "書きかけの文章"
Call(c)
WaitFor(() => WinActive(GetMock()), 4000), WaitFor(() => WinActive(c.Hwnd), 5000), Sleep(1500)
Check("書きかけの欄は変えない", c.edits[1].Value, "書きかけの文章")
Check("書きかけのときはパスワードも入れない", c.edits[2].Value, "")
c.Hide()

d := Window("TWOSTEP", ["", "Password Hidden"])
Call(d)
Check("ID だけの画面でも ID が入る", WaitFor(() => d.edits[1].Value == "dummy-user", 8000), true)
Sleep(2000)
Check("確認のあとも ID が残っている", d.edits[1].Value, "dummy-user")
if d.edits[2].Value = "" {
    d.edits[1].Visible := false, d.edits[2].Visible := true
    Call(d, 2)
    Check("次の画面でもう一度押すとパスワードが入る", WaitFor(() => d.edits[2].Value == "dummy-secret-123", 6000), true)
}
d.Hide()

; アカウントが2つある項目。2つ目のユーザー名のコピーを押す（別の exe にして、別のサービスとして扱わせる）
Run('"' StrReplace(A_AhkPath, "64.exe", "32.exe") '" "' A_ScriptDir '\blank.ahk" ' ProcessExist())
m := WinWait("GPM-TEST-BLANK", , 5)
WinActivate(m), WinWaitActive(m, , 2), ControlFocus("Edit1", m), Sleep(100)
Send("^+{Space}")
Buttons() => Uia.All(Uia.FromWindow(GetMock()), Uia.BY_ID, "copyButton")
Check("アカウントが複数なら待つ", WaitFor(() => WinActive(GetMock()) && Buttons().Length = 2, 6000), true)
Sleep(1200)
Check("選ぶまでは何も入れない", ControlGetText("Edit1", m), "")
second := Buttons()[2]
Uia.Focus(second), Sleep(100), Uia.Invoke(second)
Check("選んだほうの ID が入る", WaitFor(() => ControlGetText("Edit1", m) == "second-user", 5000), true)
Check("選んだほうのパスワードが入る", WaitFor(() => WinGetTitle(m) == "GPM-TEST-BLANK pw=second-secret", 6000), true)
Finish(failed)
