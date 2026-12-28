; Chromium で作ったデスクトップアプリで、ID 欄を選んでいなくても入るかを確かめる。使い方: electron.exe 結果ファイル
#Include lib.ahk
Run(EnvGet("GPMQA_ELECTRON"))
if !(win := WinWait("GPM-TEST-APP", , 40))
    throw Error("アプリが開かない")
Front(win), Sleep(2000)
Shows(text) => InStr(WinGetTitle(win), text) > 0
Call()
Check("起動して1回目から、ID 欄を選ばなくても両方入る", WaitFor(() => Shows("[dummy-user][dummy-secret-123]"), 25000))
Note("題名 " WinGetTitle(win))
Sleep(4500), Front(win), Send("^r"), Sleep(1500)
Check("読み込み直すと空になる", Shows("[][]"))
Call()
Check("2回目も、ID 欄を選ばなくても両方入る", WaitFor(() => Shows("[dummy-user][dummy-secret-123]"), 12000))
WinClose(win)
Finish()
