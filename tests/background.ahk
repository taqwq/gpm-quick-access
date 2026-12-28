; 検索欄の操作だけを、窓を前面に出さずに確かめる。使い方: background.ahk 結果ファイル
#Include lib.ahk
#Include ..\src\Guess.ahk
#Include ..\src\Gpm.ahk
global Cfg := {testUserData: "", profile: ""}
if !WaitFor(() => Gpm() && All("seePasswordDetails").Length, 15000)
    throw Error("GPM の画面が見えない")
gpmWindow := Gpm()
WinGetPos(, , &w, , gpmWindow), Note("窓の幅 " w)
OpenItem() {
    for row in ListRows(gpmWindow)
        if row.name = "testservice.com"
            Uia.Invoke(row.open)
    Check("項目の画面になる", WaitFor(() => !OnListPage(gpmWindow)))
}
OpenItem()
Check("項目の名前がわかる", ItemName(gpmWindow), "testservice.com")
; はじめの1回は、本人確認の分だけ時間がかかる
WaitFor(() => FindCards(gpmWindow).Length = 1, 20000)
card := FindCards(gpmWindow)[1]
Check("ユーザー名がわかる", card.id, "dummy-user")
Check("保存されているサイトがわかる", SameSite("testservice.com", card.sites[1]), 1)
started := A_TickCount
box := ApplySearch(gpmWindow, "zzz-test", &ok)
Check("検索欄を出せる", box != 0)
Check("語が入る", ok)
Note("かかった時間 " A_TickCount - started " ms")
Check("一覧に戻り、検索結果になる", WaitFor(() => OnListPage(gpmWindow) && InStr(PageUrl(), "q=zzz-test")))
ApplySearch(gpmWindow, "testservice", &ok), WaitFor(() => ListRows(gpmWindow).Length = 1)
OpenItem()
ApplySearch(gpmWindow, "", &ok)
Check("検索語なしでも一覧に戻り、欄が空になる", ok && WaitFor(() => OnListPage(gpmWindow) && !InStr(PageUrl(), "q=")))
if button := Uia.First(Uia.FromWindow(gpmWindow), Uia.BY_NAME, "時間切れにする") {
    Uia.Invoke(button)
    Check("時間切れの小窓が出る", WaitFor(() => Uia.First(Uia.FromWindow(gpmWindow), Uia.BY_NAME, "理解しました") != 0))
    ApplySearch(gpmWindow, "zzz-test", &ok)
    Check("小窓を閉じて検索できる", ok && WaitFor(() => InStr(PageUrl(), "q=zzz-test")))
}
Finish()
