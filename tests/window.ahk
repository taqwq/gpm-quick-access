; 別のアプリの代わりの窓。使い方: window.ahk 題名 親のプロセス番号
; Windows は別のアプリの伏せ字の欄を読ませないので、（ダミーの）中身を窓の題名に出す
#SingleInstance Off
g := Gui(, A_Args[1]), g.AddEdit("w300"), secret := g.AddEdit("w300 Password")
g.Show("x50 y200 NoActivate")
SetTimer(() => g.Title := A_Args[1] (secret.Value = "" ? "" : " pw=" secret.Value), 100)
ProcessWaitClose(Integer(A_Args[2]))
ExitApp()
