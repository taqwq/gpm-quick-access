; まとめて入れる動きを切った設定で、開く→検索→コピー→貼り付け→消去を確かめる。使い方: flow.exe 結果ファイル
#Include lib.ahk
target := Gui(, "GPM-TEST-TARGET")
plain := target.AddEdit("w300"), secret := target.AddEdit("w300 Password")
target.Show(), Front(target.Hwnd), secret.Focus()
other := Gui(, "GPM-TEST-OTHER"), other.AddEdit("w300"), other.Show("x50 y50 NoActivate")
OpenItem() {
    WaitFor(() => WinActive(Gpm()) && All("seePasswordDetails").Length = 1, 8000), Sleep(1000)
    Uia.Invoke(All("seePasswordDetails")[1])
    WaitFor(() => All("copyPasswordButton").Length = 1), Sleep(300)
}
CopyPassword() {
    button := All("copyPasswordButton")[1]
    Uia.Focus(button), Sleep(100), Uia.Invoke(button)
}
Call()
Check("起動して前面に出る", WaitFor(() => Gpm() && WinActive(Gpm()), 25000))
Check("検索欄に入る", WaitFor(() => SearchValue() = "testservice"))
Sleep(800)
Check("1件でも自動では開かない", InStr(PageUrl(), "testservice.com"), 0)
Call()
Check("もう一度で最小化", WaitFor(() => WinGetMinMax(Gpm()) = -1))
Check("元の窓に戻る", WaitFor(() => WinActive(target.Hwnd)))
Sleep(400), Call()
Check("最小化から戻る", WaitFor(() => WinActive(Gpm()) && !Hidden()))
OpenItem(), CopyPassword()
copied := A_TickCount
Check("伏せ字の欄に貼り付く", WaitFor(() => secret.Value = "dummy-secret-123"))
Check("GPM が最小化される", WinGetMinMax(Gpm()), -1)
Check("貼り付け直後はまだ残る", A_Clipboard, "dummy-secret-123")
Check("クリップボードが消える", WaitFor(() => A_Clipboard = "", 6000))
Note("消えるまで " A_TickCount - copied " ms")

secret.Value := "", plain.Focus()
Call(), WaitFor(() => WinActive(Gpm())), Sleep(600)
; 続けて呼んだので、開いていた項目がそのまま出る
Check("続けて呼ぶと同じ項目が出る", All("copyPasswordButton").Length, 1)
CopyPassword()
Check("普通の欄を選んでいても元の窓に戻る", WaitFor(() => WinActive(target.Hwnd)))
Sleep(1500)
Check("普通の欄にはパスワードを貼らない", plain.Value, "")
Send("^+{Backspace}"), Sleep(4000)
Check("消去を取り消せる", A_Clipboard, "dummy-secret-123")

Call(), WaitFor(() => WinActive(Gpm())), Sleep(600), secret.Focus(), CopyPassword()
Sleep(1500), A_Clipboard := "other", Sleep(3500)
Check("あとからのコピーは消さない", A_Clipboard, "other")

; Shift を押しながらコピーすると、貼り付けない。押した直後に離してもよい
secret.Value := "", Front(target.Hwnd), secret.Focus(), Call(), WaitFor(() => WinActive(Gpm())), Sleep(600)
Send("{Shift down}"), CopyPassword(), WaitFor(() => A_Clipboard = "dummy-secret-123"), Sleep(20), Send("{Shift up}"), Sleep(1500)
Check("Shift を押しながらのコピーは貼り付けない", secret.Value, "")
Check("Shift を押しながらでもコピーはできる", A_Clipboard, "dummy-secret-123")
Sleep(2500), Call(), WaitFor(() => WinActive(target.Hwnd)), Sleep(300)

; 項目を開いたままにして、別の窓から呼ぶ
Front(other.Hwnd), Sleep(300), Call()
Check("別の窓から呼ぶと一覧に戻る", WaitFor(() => WinActive(Gpm()) && !InStr(PageUrl(), "testservice.com")))
Check("検索語が入る", WaitFor(() => SearchValue() = "testservice"))
Check("一覧に1件だけ出る", WaitFor(() => All("seePasswordDetails").Length = 1))
Sleep(500), Call(), WaitFor(() => WinActive(other.Hwnd)), Sleep(400)

; 本体が異常終了しても、コピーが残らない
Front(target.Hwnd), secret.Focus(), Call(), OpenItem(), CopyPassword()
WaitFor(() => A_Clipboard = "dummy-secret-123")
app := EnvGet("GPMQA_PID")
Sleep(600), ProcessClose(app)
Check("本体を強制終了した", WaitFor(() => !ProcessExist(app)))
Check("強制終了してもクリップボードが消える", WaitFor(() => A_Clipboard = "", 2000))
Finish()
