; 偽のログイン画面に、ID とパスワードがまとめて入るかを確かめる。使い方: login.exe 結果ファイル
#Include lib.ahk
Window(name, fields) {
    g := Gui(, "GPM-TEST-" name), g.edits := []
    for opt in fields
        g.edits.Push(g.AddEdit("w300 " opt))
    return g
}
CallFrom(g, field := 1) {
    g.Show(), Front(g.Hwnd), g.edits[field].Focus(), Sleep(100), Call()
}
; 別の実行ファイルの窓。実行ファイル名ごとに別のサービスとして扱わせる
Other(exe) {
    Run('"' A_ScriptDir "\" exe '" GPM-TEST-' exe " " ProcessExist())
    return WinWait("GPM-TEST-" exe, , 5)
}
CallOther(hwnd) {
    Front(hwnd), ControlFocus("Edit1", hwnd), Sleep(100), Call()
}
; Windows のクリップボード履歴に残さない印が付いているか
Marked() => DllCall("IsClipboardFormatAvailable", "uint", DllCall("RegisterClipboardFormat", "str", "CanIncludeInClipboardHistory", "uint"))
WatchFront() {
    static last := ""
    try front := WinActive("GPM-TEST-") || WinActive("ahk_exe chrome.exe") ? "" : WinGetProcessName("A")
    catch
        return
    if front != last && front != ""
        Note("前面が " front " に変わった")
    last := front
}
SetTimer(WatchFront, 50)
nouia := EnvGet("GPMQA_PART") = "login-nouia"

a := Window("LOGIN", ["", "Password"])
A_Clipboard := "使っていた文字"
started := A_TickCount
CallFrom(a)
Check("ID が入る", WaitFor(() => a.edits[1].Value == "dummy-user", 25000))
Check("パスワードが入る", WaitFor(() => a.edits[2].Value == "dummy-secret-123", 8000))
Note("初めての呼び出しから入るまで " A_TickCount - started " ms")
Check("元の窓に戻っている", WaitFor(() => WinActive(a.Hwnd), 2000))
Check("クリップボードが消える", WaitFor(() => A_Clipboard = "", 6000))
a.edits[1].Value := "", a.edits[2].Value := ""
started := A_TickCount
CallFrom(a)
Check("2回目もパスワードまで入る", WaitFor(() => a.edits[1].Value == "dummy-user" && a.edits[2].Value == "dummy-secret-123", 10000))
Note("2回目の呼び出しから入るまで " A_TickCount - started " ms")
WaitFor(() => A_Clipboard = "", 6000), a.Hide()

b := Window("PLAIN", ["", ""])
CallFrom(b)
Check("次が普通の欄でも ID は入る", WaitFor(() => b.edits[1].Value == "dummy-user", 10000))
Sleep(2500)
Check("普通の欄にはパスワードを入れない", b.edits[2].Value, "")
b.Hide()

c := Window("FILLED", ["", "Password"])
c.edits[1].Value := "書きかけの文章"
CallFrom(c)
WaitFor(() => WinActive(Gpm()), 4000), WaitFor(() => WinActive(c.Hwnd), 8000), Sleep(1500)
Check("書きかけの欄は変えない", c.edits[1].Value, "書きかけの文章")
Check("書きかけのときはパスワードも入れない", c.edits[2].Value, "")
c.Hide()

d := Window("TWOSTEP", ["", "Password Hidden"])
CallFrom(d)
Check("ID だけの画面でも ID が入る", WaitFor(() => d.edits[1].Value == "dummy-user", 10000))
Sleep(2500)
Check("確認のあとも ID が残っている", d.edits[1].Value, "dummy-user")
d.edits[1].Visible := false, d.edits[2].Visible := true
CallFrom(d, 2)
Check("次の画面でもう一度押すとパスワードが入る", WaitFor(() => d.edits[2].Value == "dummy-secret-123", 8000))
WaitFor(() => A_Clipboard = "", 6000), d.Hide()

if !nouia {
    e := Window("PASSWORD-ONLY", ["Password"])
    Front(e.Show() || e.Hwnd), Sleep(300)
    ; 前の窓の続きとみなされないよう、いったん GPM を開いて閉じる
    Call(), WaitFor(() => WinActive(Gpm()), 5000)
    Check("パスワードだけの画面なら、ID を飛ばしてパスワードを入れる", WaitFor(() => e.edits[1].Value == "dummy-secret-123", 10000))
    e.Hide()
}

; アカウントが2つある項目
Buttons() => All("copyButton")
m := Other("multi.exe")
CallOther(m)
Check("アカウントが複数なら待つ", WaitFor(() => WinActive(Gpm()) && Buttons().Length = 2, 10000))
Sleep(1500)
Check("選ぶまでは何も入れない", ControlGetText("Edit1", m), "")
second := Buttons()[2]
Uia.Focus(second), Sleep(100), Uia.Invoke(second)
Check("押したほうの ID が入る", WaitFor(() => ControlGetText("Edit1", m) == "second-user", 6000))
Check("押したほうのパスワードが入る", WaitFor(() => WinGetTitle(m) == "GPM-TEST-multi.exe pw=second-secret", 8000))
ControlSetText("", "Edit1", m), ControlSetText("", "Edit2", m), Sleep(4500)
CallOther(m)
WaitFor(() => WinActive(Gpm()) && Buttons().Length = 2, 10000), Sleep(1500), Send("1")
Check("番号で選んだ ID が入る", WaitFor(() => ControlGetText("Edit1", m) == "first-user", 6000))
Check("番号で選んだパスワードが入る", WaitFor(() => WinGetTitle(m) == "GPM-TEST-multi.exe pw=first-secret", 8000))
Sleep(4500)

; 推定できないアプリ。使う人が検索し直して選ぶと、次から同じものを探す
n := Other("learn.exe")
CallOther(n)
Check("見つからなければ待つ", WaitFor(() => WinActive(Gpm()) && SearchValue() != "" && !All("seePasswordDetails").Length, 10000))
Sleep(2500)
Uia.SetValue(All("searchInput")[1], "testserv"), WaitFor(() => All("seePasswordDetails").Length = 1), Sleep(500)
Check("打ち直しただけでは開かない", InStr(PageUrl(), "testservice.com"), 0)
Uia.Invoke(All("seePasswordDetails")[1])
Check("選んだ項目の ID が入る", WaitFor(() => ControlGetText("Edit1", n) == "dummy-user", 8000))
Check("選んだ項目のパスワードが入る", WaitFor(() => WinGetTitle(n) == "GPM-TEST-learn.exe pw=dummy-secret-123", 8000))
Check("アプリと項目の組を覚える", WaitFor(() => InStr(FileRead(EnvGet("GPMQA_INI"), "UTF-8"), "learn.exe=testservice.com") > 0))
ControlSetText("", "Edit1", n), ControlSetText("", "Edit2", n), Sleep(4500)
CallOther(n)
Check("次からは自動で入る", WaitFor(() => WinGetTitle(n) == "GPM-TEST-learn.exe pw=dummy-secret-123", 12000))
Finish()
