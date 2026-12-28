; Edge に出した偽のログインページで、保存されているサイトと同じときだけ入ることを確かめる。使い方: browser.exe 結果ファイル
#Include lib.ahk
; ページは、入った値を題名に出す
Page(host) {
    Run('"' EnvGet("GPMQA_EDGE") '" --user-data-dir="' A_Temp '\gpmqa-edge" --no-first-run --no-default-browser-check --disable-sync --force-renderer-accessibility'
        . ' --host-resolver-rules="MAP * 127.0.0.1" --ignore-certificate-errors --new-window https://' host ':8443/')
    hwnd := WinWait("GPM-TEST-" host, , 25)
    Front(hwnd), Sleep(2000)
    return hwnd
}
good := Page("login.testservice.com")
Call()
Check("同じサイトなら ID とパスワードが入る", WaitFor(() => InStr(WinGetTitle(good), "[dummy-user][dummy-secret-123]") > 0, 25000))
Note("題名 " WinGetTitle(good))
Sleep(4500)
bad := Page("testservice.example.net")
Call()
Check("GPM は開く", WaitFor(() => WinActive(Gpm())))
WaitFor(() => All("copyPasswordButton").Length = 1, 6000), Sleep(3000)
Check("偽のサイトには入れない", InStr(WinGetTitle(bad), "[][]") > 0)
button := All("copyPasswordButton")[1]
Uia.Focus(button), Sleep(100), Uia.Invoke(button), Sleep(2500)
Check("偽のサイトには、手でコピーしても貼らない", InStr(WinGetTitle(bad), "[][]") > 0)
Finish()
