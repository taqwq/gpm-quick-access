; Edge に出した偽のログインページで、保存されているサイトと同じときだけ入ることを確かめる。使い方: browser.exe 結果ファイル
; ページは、入った値を題名に出す
#Include lib.ahk
#Include ..\src\Guess.ahk
#Include ..\src\Gpm.ahk
global Cfg := {testUserData: "", profile: ""}
Start(address) {
    Run('"' EnvGet("GPMQA_EDGE") '" --user-data-dir="' A_Temp '\gpmqa-edge" --no-first-run --no-default-browser-check --disable-sync --force-renderer-accessibility'
        . ' --host-resolver-rules="MAP * 127.0.0.1" --ignore-certificate-errors --new-window https://' address)
    if !(hwnd := WinWait("GPM-TEST-", , 60))
        throw Error("Edge が開かない")
    Front(hwnd), Sleep(2500)
    return hwnd
}
GoToPage(address) {
    Front(edge), Send("^l"), Sleep(200), SendText("https://" address), Send("{Enter}")
    host := RegExReplace(address, ":.*$")
    if !WaitFor(() => InStr(WinGetTitle(edge), "GPM-TEST-" host), 15000)
        throw Error("ページを開けない")
    Sleep(1500)
}
Shows(text) => InStr(WinGetTitle(edge), text) > 0
GOOD := "login.testservice.com:8443", BAD := "testservice.example.net:8443"
global edge := Start(GOOD "/both")

if EnvGet("GPMQA_PART") = "browser" {
    Call()
    Check("同じサイトなら ID とパスワードが入る", WaitFor(() => Shows("[dummy-user][dummy-secret-123]"), 25000))
    Note("題名 " WinGetTitle(edge))
    Sleep(4000)
    ; ID の次の画面で、ドメインが変わる場合
    GoToPage(GOOD "/id"), Call()
    Check("ID だけのページに ID が入る", WaitFor(() => Shows("[dummy-user][]"), 12000)), Sleep(3500)
    GoToPage(BAD "/pw"), Call(), Sleep(3000)
    Check("続きの画面が別のサイトなら入れない", Shows("[][]"))
    GoToPage(GOOD "/pw"), Call()
    Check("続きの画面が同じサイトなら入る", WaitFor(() => Shows("[][dummy-secret-123]"), 12000)), Sleep(3500)
    GoToPage(BAD "/both"), Call()
    Check("偽のサイトでも GPM は開く", WaitFor(() => WinActive(Gpm())))
    WaitFor(() => All("copyPasswordButton").Length = 1, 6000), Sleep(3000)
    Check("偽のサイトには入れない", Shows("[][]"))
    ; 全画面で本物のアドレス欄が見えないときに、ページの中の部品をアドレス欄と取り違えないこと
    GoToPage(BAD "/fake"), Send("{F11}"), Sleep(2000), Call()
    Check("アドレス欄のふりをしたページでも GPM は開く", WaitFor(() => WinActive(Gpm()))), Sleep(6000)
    Check("アドレス欄のふりをしたページには入れない", Shows("[][]"))
} else {
    ; まとめて入れる動きを切った設定。使う人が自分でコピーする
    Copy() {
        WaitFor(() => WinActive(Gpm()) && SearchValue() != "", 25000), Sleep(1200)
        ; 偽のサイトから呼んだときも、本物のサイトの項目を開かせる
        Uia.SetValue(All("searchInput")[1], "testservice")
        WaitFor(() => ListRows(Gpm()).Length = 1 && ListRows(Gpm())[1].name = "testservice.com"), Sleep(300)
        Uia.Invoke(All("seePasswordDetails")[1])
        WaitFor(() => All("copyPasswordButton").Length = 1), Sleep(300)
        button := All("copyPasswordButton")[1]
        Uia.Focus(button), Sleep(100), Uia.Invoke(button)
    }
    GoToPage(GOOD "/pw"), Click("400 400"), Send("{Tab}"), Sleep(200)
    Call(), Copy()
    Check("同じサイトなら、手でコピーしたものを貼る", WaitFor(() => Shows("[][dummy-secret-123]"), 8000)), Sleep(3500)
    GoToPage(BAD "/pw"), Call(), Copy()
    Check("コピーはできている", WaitFor(() => A_Clipboard == "dummy-secret-123", 2000)), Sleep(3000)
    Check("偽のサイトには、手でコピーしても貼らない", Shows("[][]"))
}
Finish()
