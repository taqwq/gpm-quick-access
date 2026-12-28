; 検索欄の操作だけを、窓を前面に出さずに確かめる。使い方: background.ahk 結果ファイル 窓の題名の一部 [detail]
; detail を付けると、偽の画面の「項目を開く」も使う。サービス名などは出力しない
#SingleInstance Off
#Include ..\Uia.ahk
#Include ..\Search.ahk
SetTitleMatchMode(2)
out := "", failed := 0
OnError((e, *) => (FileAppend(out "ERROR " e.Message "`n" e.Stack "`n", A_Args[1], "UTF-8"), ExitApp(99)))
Check(name, ok) {
    global out, failed
    failed += !ok, out .= (ok ? "ok   " : "FAIL ") name "`n"
}
WaitFor(fn, ms := 3000) {
    end := A_TickCount + ms
    while A_TickCount < end {
        try if fn()
            return true
        Sleep(50)
    }
    return false
}
gpm := WinWait(A_Args[2] " ahk_class Chrome_WidgetWin_1", , 10)
Address() => Uia.GetValue(Uia.First(Uia.FromWindow(gpm), Uia.BY_CLASS, "OmniboxViewViews"))
WinGetPos(, , &w, , gpm)
out .= "     窓の幅 " w "、はじめの画面は" (OnListPage(gpm) ? "一覧" : "一覧以外") "`n"
detail := A_Args.Length > 2
OpenItem() {
    global out
    deadline := A_TickCount + 8000
    while !(item := Uia.First(Uia.FromWindow(gpm), Uia.BY_NAME, "項目を開く")) {
        if A_TickCount > deadline {
            out .= "     見えているボタンの数 " Uia.All(Uia.FromWindow(gpm), Uia.BY_TYPE, Uia.BUTTON).Length "`n"
            throw Error("偽の画面のボタンが見えない")
        }
        Sleep(100)
    }
    Uia.Invoke(item)
    Check("項目の画面になる", WaitFor(() => !OnListPage(gpm)))
}
if detail
    Sleep(500), OpenItem()
t := A_TickCount
box := ApplySearch(gpm, "zzz-test", &ok)
Check("検索欄を出せる", box != 0)
Check("語が入る", ok)
out .= "     かかった時間 " A_TickCount - t " ms`n"
Check("一覧に戻り、検索結果になる", WaitFor(() => OnListPage(gpm) && InStr(Address(), "q=zzz-test")))
if detail
    OpenItem()
box := ApplySearch(gpm, "", &ok)
Check("検索語なしでも一覧に戻り、欄が空になる", ok && WaitFor(() => OnListPage(gpm) && !InStr(Address(), "q=")))
if detail {
    Uia.Invoke(Uia.First(Uia.FromWindow(gpm), Uia.BY_NAME, "時間切れにする"))
    Check("時間切れの小窓が出る", WaitFor(() => Uia.First(Uia.FromWindow(gpm), Uia.BY_NAME, "理解しました") != 0))
    ApplySearch(gpm, "zzz-test", &ok)
    Check("小窓を閉じて検索できる", ok && WaitFor(() => InStr(Address(), "q=zzz-test")))
}
FileAppend(out, A_Args[1], "UTF-8")
ExitApp(failed)
