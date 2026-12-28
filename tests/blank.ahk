; run.ahk と login.ahk が使う、別のアプリの代わりの窓。親が終わったら閉じる
; Windows は別のアプリの伏せ字の欄を読ませないので、（ダミーの）中身を窓の題名に出す
#SingleInstance Off
g := Gui(, "GPM-TEST-BLANK"), g.AddEdit("w300"), secret := g.AddEdit("w300 Password")
g.Show("x50 y200 NoActivate")
SetTimer(() => g.Title := "GPM-TEST-BLANK" (secret.Value = "" ? "" : " pw=" secret.Value), 100)
ProcessWaitClose(A_Args[1])
ExitApp()
