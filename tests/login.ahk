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
nouia := EnvGet("GPMQA_PART") = "login-nouia"

a := Window("LOGIN", ["", "Password"])
A_Clipboard := "使っていた文字"
started := A_TickCount
CallFrom(a)
Check("ID が入る", WaitFor(() => a.edits[1].Value == "dummy-user", 25000))
Check("パスワードが入る", WaitFor(() => a.edits[2].Value == "dummy-secret-123", 8000))
Note("初めての呼び出しから入るまで " A_TickCount - started " ms")
Check("元の窓に戻っている", WaitFor(() => WinActive(a.Hwnd), 2000))
Check("終わったら、GPM の窓は最小化され、透明でなくなっている", WaitFor(() => WinGetMinMax(Gpm()) = -1 && !Hidden(), 2000))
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
CallFrom(d), Sleep(2500)
Check("パスワード欄が無いうちにもう一度押しても、何も入れない", d.edits[1].Value d.edits[2].Value, "dummy-user")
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

Finish()
