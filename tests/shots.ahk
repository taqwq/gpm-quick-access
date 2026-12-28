; 画面の見た目を確かめるための画像を撮る。使い方: shots.exe 結果ファイル。画像は dist\shots に置く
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
global APP_NAME := "GPM Quick Access", APP_VERSION := "0.9.2", S := {busy: false, delivering: false}
Toggle() => 0
OpenWindow() => 0
FocusOrigin() => false
ApplyConfig() => 0
RegisterHotkey(key := "") => true
ini := A_Temp "\gpmqa-shots.ini"
global Cfg := 0
back := Gui("-DPIScale", "Sign in"), back.BackColor := "E8E8E8"
back.AddText("x40 y40", "Username"), back.AddEdit("x40 y60 w300", "dummy-user"), back.AddEdit("x40 y100 w300 Password", "dummy")
for lang in ["ja", "en"] {
    global Cfg := LoadConfig(ini)
    Cfg.language := lang
    back.Show("x150 y120 w640 h300")
    Tip(Msg("filled"), 60000, back.Hwnd), Shot(lang "-strip")
    Tip(Msg("idOnlyUnsure", "Ctrl+Shift+Space"), 60000, back.Hwnd), Shot(lang "-strip-long")
    Tip(Msg("chooseAccount") "`n1`tfirst-user@example.com`n2`tsecond-user@example.com`n0`t" Msg("chooseOther") "`nEsc`t" Msg("cancel"), 60000, back.Hwnd), Shot(lang "-strip-pick")
    Strip.Hide(), back.Hide()
    ShowGuide(), Shot(lang "-guide"), Windows.Close("guide")
    ShowSettings(), Shot(lang "-settings"), Windows.Close("settings")
    ShowSettings(Msg("setHotkeyBad", "Ctrl+Shift+Space")), Shot(lang "-settings-bad"), Windows.Close("settings")
    ShowCheck(), Shot(lang "-check"), Windows.Close("check")
}
FileDelete(ini)
Finish()
