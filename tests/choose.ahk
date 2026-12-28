; 使う人が選ぶ場面を確かめる。アカウントが複数あるときと、推定が外れたとき。使い方: choose.exe 結果ファイル
#Include lib.ahk
; 別の実行ファイルの窓。実行ファイル名ごとに別のサービスとして扱わせる
Other(exe) {
    Run('"' A_ScriptDir "\" exe '" GPM-TEST-' exe " " ProcessExist())
    return WinWait("GPM-TEST-" exe, , 5)
}
CallOther(hwnd) {
    Front(hwnd), ControlFocus("Edit1", hwnd), Sleep(100), Call()
}
; アカウントが2つある項目
Buttons() => All("copyButton")
m := Other("multi.exe")
CallOther(m)
Check("アカウントが複数なら待つ", WaitFor(() => WinActive(Gpm()) && Buttons().Length = 2, 25000))
Sleep(1500)
Check("選ぶまでは何も入れない", ControlGetText("Edit1", m), "")
Check("アカウントを番号で選ぶ間、GPM の画面は見せない", Hidden())
Shot(EnvGet("GPMQA_PART") "-pick")
second := Buttons()[2]
Uia.Focus(second), Sleep(100), Uia.Invoke(second)
Check("押したほうの ID が入る", WaitFor(() => ControlGetText("Edit1", m) == "second-user", 12000))
Check("押したほうのパスワードが入る", WaitFor(() => WinGetTitle(m) == "GPM-TEST-multi.exe pw=second-secret", 8000))
ControlSetText("", "Edit1", m), ControlSetText("", "Edit2", m), Sleep(4500)
CallOther(m)
WaitFor(() => WinActive(Gpm()) && Buttons().Length = 2, 10000), Sleep(1500), Send("1")
Check("番号で選んだ ID が入る", WaitFor(() => ControlGetText("Edit1", m) == "first-user", 6000))
Check("番号で選んだパスワードが入る", WaitFor(() => WinGetTitle(m) == "GPM-TEST-multi.exe pw=first-secret", 8000))
Sleep(4500)

; 番号を選ぶところで、Esc と 0
CallOther(m), WaitFor(() => WinActive(Gpm()), 5000), Sleep(300), Send("{Escape}")
Check("探している間の Esc でも、元の窓に戻る", WaitFor(() => WinActive(m) && WinGetMinMax(Gpm()) = -1, 3000)), Sleep(500)
CallOther(m), WaitFor(() => WinActive(Gpm()), 5000), Sleep(2500), Uia.SetValue(All("searchInput")[1], "oth")
Check("隠している間に検索欄が変わったら、GPM の画面を見せる", WaitFor(() => WinActive(Gpm()) && !Hidden(), 4000)), Sleep(300)
Call(), WaitFor(() => WinActive(m), 3000), Sleep(500)
CallOther(m), WaitFor(() => WinActive(Gpm())), Sleep(2500), Send("{Escape}")
Check("Esc で元の窓に戻る", WaitFor(() => WinActive(m) && WinGetMinMax(Gpm()) = -1 && !Hidden(), 3000))
CallOther(m), WaitFor(() => WinActive(Gpm())), Sleep(2500), Send("0")
Check("0 で、GPM の画面を見せて一覧に戻る", WaitFor(() => !Hidden() && All("seePasswordDetails").Length = 1, 5000)), Sleep(2500)
Check("0 のあとは、勝手に開かない", All("seePasswordDetails").Length, 1)
Call(), WaitFor(() => WinActive(m), 3000), Sleep(500)

; 途中でほかの窓に移ったら、あとで GPM で別の項目を開いても、元の窓には入れない
ControlSetText("", "Edit1", m), ControlSetText("", "Edit2", m)
aside := Gui(, "GPM-TEST-AWAY"), aside.AddEdit("w200")
; 2回目は、移っている間に本体の動きが止まっていても見落とさないこと
Freeze(on) {
    process := DllCall("OpenProcess", "uint", 0x800, "int", 0, "uint", EnvGet("GPMQA_PID"), "ptr")
    DllCall("ntdll\" (on ? "NtSuspendProcess" : "NtResumeProcess"), "ptr", process)
    DllCall("CloseHandle", "ptr", process)
}
for frozen in [false, true] {
    CallOther(m), WaitFor(() => WinActive(Gpm()) && Buttons().Length = 2, 10000), Sleep(1000)
    aside.Show(), Front(aside.Hwnd), Sleep(1000)
    if frozen
        Freeze(true)
    Sleep(5500), Front(Gpm())
    if frozen
        Freeze(false)
    Sleep(500), Send("1"), Sleep(3000)
    Check("ほかの窓に移ったあとは入れない" (frozen ? "（本体が止まっていたとき）" : ""), ControlGetText("Edit1", m), "")
    aside.Hide()
}
aside.Destroy()

; 推定できないアプリ。使う人が検索し直して選ぶと、次から同じものを探す
n := Other("learn.exe")
CallOther(n)
Check("見つからなければ GPM の画面を見せて待つ", WaitFor(() => WinActive(Gpm()) && !Hidden() && SearchValue() != "" && !All("seePasswordDetails").Length, 10000))
Sleep(2500), Shot(EnvGet("GPMQA_PART") "-search")
WinGetPos(, , &width, &height, Gpm())
Check("見せるときは小さくする", width <= 720 * A_ScreenDPI / 96 && height <= 620 * A_ScreenDPI / 96)
ControlSetText("書きかけ", "Edit1", n)
Uia.SetValue(All("searchInput")[1], "testserv"), WaitFor(() => All("seePasswordDetails").Length = 1), Sleep(500)
Check("打ち直しただけでは開かない", InStr(PageUrl(), "testservice.com"), 0)
Uia.Invoke(All("seePasswordDetails")[1])
Check("ID 欄に文字があれば入れない", WaitFor(() => WinActive(n), 8000)), Sleep(2500)
Check("入らなかったものは覚えない", InStr(FileRead(EnvGet("GPMQA_INI"), "UTF-8"), "learn.exe="), 0)
ControlSetText("", "Edit1", n), CallOther(n)
Check("もう一度押すと、はじめの画面から探し直す", WaitFor(() => WinActive(Gpm()) && !Hidden() && !InStr(PageUrl(), "testservice.com") && SearchValue() != "testserv", 10000)), Sleep(2500)
Uia.SetValue(All("searchInput")[1], "testserv"), WaitFor(() => All("seePasswordDetails").Length = 1), Sleep(500)
Uia.Invoke(All("seePasswordDetails")[1])
Check("選んだ項目の ID が入る", WaitFor(() => ControlGetText("Edit1", n) == "dummy-user", 8000))
Check("選んだ項目のパスワードが入る", WaitFor(() => WinGetTitle(n) == "GPM-TEST-learn.exe pw=dummy-secret-123", 8000))
Check("アプリと項目の組を覚える", WaitFor(() => InStr(FileRead(EnvGet("GPMQA_INI"), "UTF-8"), "learn.exe=testservice.com") > 0))
ControlSetText("", "Edit1", n), ControlSetText("", "Edit2", n), Sleep(4500)
CallOther(n)
Check("次からは自動で入る", WaitFor(() => WinGetTitle(n) == "GPM-TEST-learn.exe pw=dummy-secret-123", 12000))
Finish()
