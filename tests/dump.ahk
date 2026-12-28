; GPM の画面にある部品を書き出す（偽のデータで動かしている GitHub の Windows 用）。使い方: dump.ahk 結果ファイル
#SingleInstance Off
#Include ..\Uia.ahk
out := ""
OnError((e, *) => (FileAppend(out "ERROR " e.Message " " e.Line "`n" e.Stack, A_Args[1], "UTF-8"), ExitApp(1)))
Line(t) {
    global out .= t "`n"
}
WindowAppId(hwnd) {
    iid := Buffer(16), key := Buffer(20), value := Buffer(24, 0)
    DllCall("ole32\CLSIDFromString", "wstr", "{886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99}", "ptr", iid)
    DllCall("ole32\CLSIDFromString", "wstr", "{9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3}", "ptr", key)
    NumPut("uint", 5, key, 16)
    if DllCall("shell32\SHGetPropertyStoreForWindow", "ptr", hwnd, "ptr", iid, "ptr*", &store := 0) || !store
        return ""
    store := ComValue(13, store)
    ComCall(5, store, "ptr", key, "ptr", value)
    return NumGet(value, 0, "ushort") = 31 ? StrGet(NumGet(value, 8, "ptr"), "UTF-16") : ""
}
Dump(title) {
    Line("== " title)
    for hwnd in WinGetList("ahk_class Chrome_WidgetWin_1") {
        if WinGetTitle(hwnd) = ""
            continue
        Line("-- " WinGetTitle(hwnd) " | " WindowAppId(hwnd))
        if !InStr(WindowAppId(hwnd), "_crx_")
            continue
        global gpm := hwnd
        for type in [50000, 50004, 50005, 50020, 50003, 50030]
            for el in Uia.All(Uia.FromWindow(hwnd), Uia.BY_TYPE, type)
                Line(type " id=" Uia.AutomationId(el) " class=" Uia.ClassName(el) " name=" Uia.Name(el) " value=" (type = 50020 ? "" : Uia.GetValue(el)))
    }
}
Formats() {
    s := "", f := 0
    DllCall("OpenClipboard", "ptr", A_ScriptHwnd)
    while f := DllCall("EnumClipboardFormats", "uint", f) {
        b := Buffer(256, 0), DllCall("GetClipboardFormatName", "uint", f, "ptr", b, "int", 120)
        s .= f ":" StrGet(b) " "
    }
    DllCall("CloseClipboard")
    return s
}
Front() {
    try return WinGetProcessName("A") " " WinGetTitle("A")
    return "?"
}
gpm := 0
loop 60 {
    for hwnd in WinGetList("ahk_class Chrome_WidgetWin_1")
        if InStr(WindowAppId(hwnd), "_crx_") && Uia.All(Uia.FromWindow(hwnd), Uia.BY_ID, "seePasswordDetails").Length
            break 2
    Sleep(250)
}
Dump("一覧")
if gpm {
    WinActivate(gpm), Sleep(500)
    for el in Uia.All(Uia.FromWindow(gpm), Uia.BY_ID, "seePasswordDetails")
        if InStr(Uia.Name(el), A_Args[2]) {
            Uia.Invoke(el)
            break
        }
    Sleep(4000), Line("前面 " Front())
    Dump("項目")
    for id in ["copyButton", "copyPasswordButton"] {
        A_Clipboard := ""
        if el := Uia.First(Uia.FromWindow(gpm), Uia.BY_ID, id) {
            Uia.Invoke(el), Sleep(2000)
            Line(id " → [" A_Clipboard "] " Formats() " 前面 " Front())
        }
    }
    Dump("コピーのあと")
}
FileAppend(out, A_Args[1], "UTF-8")
ExitApp()
