; 画面の見た目を確かめるための画像を撮る。使い方: shots.exe 結果ファイル。画像は dist\shots に置く
#Include lib.ahk
#Include ..\src\Strings.ahk
#Include ..\src\Config.ahk
#Include ..\src\Clip.ahk
#Include ..\src\Guess.ahk
#Include ..\src\Gpm.ahk
#Include ..\src\Fill.ahk
#Include ..\src\Log.ahk
#Include ..\src\Ui.ahk
global APP_NAME := "GPM Quick Access", APP_VERSION := "0.9.0", S := {busy: false, delivering: false}
Toggle() => 0
OpenWindow() => 0
ApplyConfig() => 0
RegisterHotkey(key := "") => true
folder := A_ScriptDir "\..\shots", DirCreate(folder)
ini := A_Temp "\gpmqa-shots.ini"
global Cfg := 0
back := Gui("-DPIScale", "Sign in"), back.BackColor := "E8E8E8"
back.AddText("x40 y40", "Username"), back.AddEdit("x40 y60 w300", "dummy-user"), back.AddEdit("x40 y100 w300 Password", "dummy")
FileAppend("
(
param($out)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
$i = New-Object Drawing.Bitmap $b.Width, $b.Height
[Drawing.Graphics]::FromImage($i).CopyFromScreen(0, 0, 0, 0, $i.Size)
$i.Save($out)
)", script := A_Temp "\gpmqa-shot.ps1")
Shot(name) {
    Sleep(500)
    RunWait('powershell -NoProfile -ExecutionPolicy Bypass -File "' script '" "' folder "\" name '.png"', , "Hide")
    Check(name, FileExist(folder "\" name ".png") != "")
}
for lang in ["ja", "en"] {
    global Cfg := LoadConfig(ini)
    Cfg.language := lang
    back.Show("x150 y120 w640 h300")
    Tip(Msg("filled"), 60000, back.Hwnd), Shot(lang "-strip")
    Tip(Msg("idOnlyUnsure", "Ctrl+Shift+Space"), 60000, back.Hwnd), Shot(lang "-strip-long")
    Tip(Msg("chooseAccount") "`n1   first-user@example.com`n2   second-user@example.com", 60000, back.Hwnd), Shot(lang "-strip-pick")
    Strip.Hide(), back.Hide()
    ShowGuide(), Shot(lang "-guide"), Windows.Close("guide")
    ShowSettings(), Shot(lang "-settings"), Windows.Close("settings")
    ShowSettings(Msg("setHotkeyBad", "Ctrl+Shift+Space")), Shot(lang "-settings-bad"), Windows.Close("settings")
    ShowCheck(), Shot(lang "-check"), Windows.Close("check")
}
FileDelete(ini), FileDelete(script)
Finish()
