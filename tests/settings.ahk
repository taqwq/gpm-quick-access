; 設定の窓を実際に操作して、保存される中身を確かめる。使い方: settings.exe 結果ファイル
; 窓は別に起動した自分（2つ目の引数が設定ファイル）が出し、こちらからボタンとキーで操作する
#Include lib.ahk
#Include ..\src\Strings.ahk
#Include ..\src\Config.ahk
#Include ..\src\Clip.ahk
#Include ..\src\Guess.ahk
#Include ..\src\Gpm.ahk
#Include ..\src\Fill.ahk
#Include ..\src\View.ahk
#Include ..\src\Log.ahk
#Include ..\src\Ui.ahk
global APP_NAME := "GPM-TEST", APP_VERSION := "0", S := {}
Toggle() => 0
OpenWindow() => 0
FocusOrigin() => false
ApplyConfig() => ExitApp()
; Ctrl+F7 だけは、ほかのアプリが使っていることにする
RegisterHotkey(key := "") => key != "^F7"
if A_Args.Length > 1 {
    global Cfg := LoadConfig(A_Args[2])
    Cfg.language := "ja"
    ShowSettings()
    Persistent()
    return
}

ini := A_Temp "\gpmqa-settings-" A_TickCount ".ini", host := 0
global Cfg := {language: "ja"}
Title() => Msg("setTitle") " - " APP_NAME
Open() {
    global host
    Run('"' A_ScriptFullPath '" "' A_Args[1] '" "' ini '"', , , &host)
    global win := WinWait(Title(), , 5)
    Front(win), Sleep(300)
}
Push(key) => ControlClick(Msg(key), win, , , , "NA")
Change(keys) {
    Push("setChange"), Sleep(500), Send(keys), Sleep(600)
}
; 断りの小窓が出たら閉じる
Refused() {
    found := WaitFor(() => WinExist(APP_NAME " ahk_class #32770"), 3000)
    try WinClose(APP_NAME " ahk_class #32770")
    Sleep(300)
    return found
}
Closed() => WaitFor(() => !ProcessExist(host), 3000)
Saved(section, key) => ReadIni(ini)[section].Get(key, "")
Answer(text) {
    WinWaitActive("ahk_class #32770", , 3), SendText(text), Send("{Enter}"), Sleep(500)
}

Open(), Change("^!k")
Check("押したキーが出る", ControlGetText("Edit1", win), "Ctrl+Alt+K")
ControlSetText("abc", "Edit2", win), Push("save")
Check("保存すると反映して閉じる", Closed())
Check("キーを保存する", Saved("general", "hotkey"), "^!k")
Check("おかしな秒数は、元の値のまま", Saved("general", "clearseconds"), "10")

Open(), Change("k")
Check("修飾キーなしは断る", Refused())
Check("断ったあとは元のキーのまま", ControlGetText("Edit1", win), "Ctrl+Alt+K")
Change("^+{Backspace}")
Check("クリップボードを残すキーと同じものは断る", Refused())
Change("^{F7}"), Push("save")
Check("登録できないキーは断る", Refused())
Check("登録できないキーは保存しない", Saved("general", "hotkey"), "^!k")
Check("設定の窓は開いたまま", WinExist(win) > 0)
ControlSetText("25", "Edit2", win), Change("^!j"), Push("save")
Check("直せば保存できる", Closed() && Saved("general", "hotkey") Saved("general", "clearseconds") = "^!j25")

Open(), Push("setAdd"), Answer("C:\Games\My Game.exe"), Answer("MyGame.com"), Push("save")
Check("アプリを足せる", Closed() && Saved("services", "my game.exe") == "MyGame.com")
Cfg := LoadConfig(ini)
changed := Cfg.services.Clone(), changed["my game.exe"] := "mygame.com", SaveServices(changed)
Check("大文字と小文字だけの違いも保存する", Saved("services", "my game.exe"), "mygame.com")

FileSetAttrib("+R", ini), Open(), Push("save")
Check("書き込めないときは知らせる", Refused())
; キーを待っている間に窓を閉じたら、次に打つキーを奪わない
Push("setChange"), Sleep(300), Push("cancel"), Sleep(500)
box := Gui(, "GPM-TEST-BOX"), field := box.AddEdit("w200"), box.Show(), Front(box.Hwnd), field.Focus(), Send("k"), Sleep(300)
Check("キーを待つ間に閉じたら、待つのもやめる", field.Value, "k")
ProcessClose(host)
FileSetAttrib("-R", ini), FileDelete(ini)
try FileDelete(ini ".new")
Finish()
