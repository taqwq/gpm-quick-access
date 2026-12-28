# ログイン時の自動起動を登録して、すぐ起動する。-Remove で登録を外す。
param([switch]$Remove)
$ErrorActionPreference = 'Stop'
$link = Join-Path ([Environment]::GetFolderPath('Startup')) 'GpmQuickAccess.lnk'
if ($Remove) {
    if (Test-Path -LiteralPath $link) { Remove-Item -LiteralPath $link }
    '自動起動を外しました。動いているものは、画面右下のアイコンを右クリック →「終了」で止めてください。'
    return
}
$ahk = "$env:ProgramFiles\AutoHotkey\v2\AutoHotkey64.exe", "$env:LOCALAPPDATA\Programs\AutoHotkey\v2\AutoHotkey64.exe" |
    Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $ahk) { throw 'AutoHotkey v2 がありません。先に  winget install AutoHotkey.AutoHotkey  を実行してください。' }
$s = (New-Object -ComObject WScript.Shell).CreateShortcut($link)
$s.TargetPath = $ahk
$s.Arguments = '"' + (Join-Path $PSScriptRoot 'GpmQuickAccess.ahk') + '"'
$s.WorkingDirectory = $PSScriptRoot
$s.Save()
# エクスプローラー経由で起動し、このターミナルを閉じても動き続けるようにする
explorer.exe $link
"自動起動を登録して、起動しました: $link"
