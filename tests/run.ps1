# 偽の GPM の画面で動作を確かめる。普段使いの Chrome やパスワードには触らない。
# 窓が前面に出て勝手に操作されるので、その間はキーボードとマウスに触らない（1つ 15〜30 秒）。
# 片方だけなら  run.ps1 -Parts search
# background は窓を前面に出さないので、作業中でも流せる。ほかは GitHub に push すれば、向こうの Windows で流れる
param([string[]]$Parts = @("unit", "background", "login", "login-nouia", "ui", "search"), [double]$WaitIdle = 0)
$d = Split-Path $PSScriptRoot
$tmp = Join-Path $env:TEMP 'gpm-quick-access-test'
New-Item -ItemType Directory -Force $tmp | Out-Null
$ahk = "$env:ProgramFiles\AutoHotkey\v2\AutoHotkey64.exe", "$env:LOCALAPPDATA\Programs\AutoHotkey\v2\AutoHotkey64.exe" | Where-Object { Test-Path $_ } | Select-Object -First 1
$page = 'file:///' + $PSScriptRoot.Replace('\', '/') + '/mock.html'
@"
[General]
ClearSeconds=3
Debug=1
AutoFill=0
TestTitle=GPM-MOCK-WINDOW
TestLaunch="C:\Program Files\Google\Chrome\Application\chrome.exe" --user-data-dir="$tmp\chrome" --no-first-run --no-default-browser-check --app=$page
[Services]
AutoHotkey64.exe=testservice
"@ | Out-File "$tmp\test.ini" -Encoding utf8
# login はまとめて入れる動き、login-nouia は欄の種類を教えてくれないアプリ（Steam など）での動き
$ini = Get-Content "$tmp\test.ini" -Encoding utf8
$ini += 'AutoHotkey32.exe=multi'
$ini -replace 'AutoFill=0', 'AutoFill=1' | Out-File "$tmp\login.ini" -Encoding utf8
$ini -replace 'AutoFill=0', "AutoFill=1`nTestNoUia=1" | Out-File "$tmp\login-nouia.ini" -Encoding utf8
$log = "$d\debug.log"
$test = Join-Path $PSScriptRoot 'run.ahk'
# -WaitIdle 分数: PC を触る手が5秒止まるまで待ってから、各テストを始める
Add-Type -Namespace Native -Name Idle -MemberDefinition '[StructLayout(LayoutKind.Sequential)] public struct Info { public uint Size; public uint Time; } [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref Info i); public static uint Ms() { var i = new Info(); i.Size = 8; GetLastInputInfo(ref i); return (uint)Environment.TickCount - i.Time; }'
$bad = 0
function Show-Result($title, $file) {
    "--- $title"
    if (-not (Test-Path $file)) { "結果がない"; $script:bad++; return }
    $lines = @(Get-Content $file -Encoding utf8)
    $lines
    if (-not ($lines -match "^ok ") -or ($lines -match "^(FAIL|ERROR|ABORT)")) { $script:bad++ }
}
foreach ($part in $Parts) {
    if ($part -notin 'unit', 'background') {
        $limit = (Get-Date).AddMinutes($WaitIdle)
        while ([Native.Idle]::Ms() -lt 5000 -and (Get-Date) -lt $limit) { Start-Sleep -Milliseconds 300 }
    }
    $out = "$tmp\$part.txt"
    foreach ($f in $out, $log) { if (Test-Path $f) { Remove-Item $f } }
    if ($part -eq 'background') {
        Start-Process 'C:\Program Files\Google\Chrome\Application\chrome.exe' "--user-data-dir=`"$tmp\chrome`" --no-first-run --no-default-browser-check --force-renderer-accessibility --disable-features=CalculateNativeWinOcclusion --app=$page"
        $t = Start-Process $ahk "/ErrorStdOut `"$PSScriptRoot\background.ahk`" `"$out`" GPM-MOCK-WINDOW detail" -PassThru
        if (-not $t.WaitForExit(30000)) { "${part}: 時間切れ"; $t.Kill() }
        Show-Result $part $out
        continue
    }
    $r = $null
    if ($part -ne 'unit') {
        $r = Start-Process $ahk "/ErrorStdOut `"$d\GpmQuickAccess.ahk`" `"$tmp\$(if ($part -like 'login*') { $part } else { 'test' }).ini`"" -PassThru
        Start-Sleep -Milliseconds 800
    }
    $t = if ($part -like 'login*') { Start-Process $ahk "/ErrorStdOut `"$PSScriptRoot\login.ahk`" `"$out`"" -PassThru }
         else { Start-Process $ahk "/ErrorStdOut `"$test`" --$part `"$out`"" -PassThru }
    if (-not $t.WaitForExit(55000)) { "${part}: 時間切れ"; $t.Kill() }
    if ($r -and -not $r.HasExited) { $r.Kill() }
    Show-Result $part $out
    if (Test-Path $log) { "--- $part の動作の記録"; Get-Content $log -Encoding utf8 }
}
if (Test-Path $log) { Remove-Item $log }
exit $bad
