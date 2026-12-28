; 試験で共通に使うもの
#SingleInstance Off
#Warn VarUnset, StdOut
#Warn Unreachable, StdOut
#Include ..\src\Uia.ahk
SetTitleMatchMode(2)
global results := "", failed := 0

Check(name, got, want := true) {
    global results, failed
    ok := got == want
    failed += !ok
    results .= (ok ? "ok   " : "FAIL ") name (ok ? "" : "  got=[" got "] want=[" want "]") "`n"
}
Note(text) {
    global results .= "     " text "`n"
}
Finish(code := failed) {
    FileAppend(results, A_Args[1], "UTF-8")
    ExitApp(code)
}
OnError(Fatal)
Fatal(e, *) {
    global results .= "ERROR " e.Message " " e.Extra "`n" e.Stack "`n"
    Finish(99)
}
WaitFor(fn, ms := 5000) {
    end := A_TickCount + ms
    while A_TickCount < end {
        try if fn()
            return true
        Sleep(50)
    }
    return false
}
; GPM の窓。偽の画面か、本物のアプリの窓（題名に「- Google Chrome」が付くほうは、ふつうのブラウザーの窓）
Gpm() {
    for hwnd in WinGetList("ahk_class Chrome_WidgetWin_1 ahk_exe chrome.exe")
        if (title := WinGetTitle(hwnd)) = "GPM-MOCK-WINDOW" || title ~= "^Google " && !(title ~= "Google Chrome$")
            return hwnd
    return 0
}
All(id) => Uia.All(Uia.FromWindow(Gpm()), Uia.BY_ID, id)
PageUrl() => Uia.GetValue(Uia.First(Uia.FromWindow(Gpm()), Uia.BY_CLASS, "OmniboxViewViews"))
SearchValue() => Uia.GetValue(All("searchInput")[1])
Front(hwnd) {
    WinActivate(hwnd)
    if !WinWaitActive(hwnd, , 3)
        throw Error("試験の窓を前面に出せない。前面=" WinGetProcessName("A"))
}
Call() => Send("^+{Space}")
SendLevel(1)
