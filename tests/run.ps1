# 試験を流す。普段使いの Chrome やパスワードには触らない。
# 手元で流してよいのは、窓を前面に出さない unit と background だけ（AutoHotkey が要る）。
# ほかは GitHub の Windows で流れる。build\build.ps1 で作った実行ファイルを使うので、AutoHotkey は要らない
param([string[]]$Parts = @('unit', 'background'), [string]$Dist = "$(Split-Path $PSScriptRoot)\dist", [switch]$Real, [string]$Lang = 'ja')
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
if (-not $env:GITHUB_ACTIONS -and ($Parts | Where-Object { $_ -notin 'unit', 'background' })) { throw 'この試験は窓を前面に出すので、GitHub の Windows でだけ流します' }
$root = Split-Path $PSScriptRoot
$tmp = Join-Path $env:TEMP "gpm-quick-access-test-$PID"
New-Item -ItemType Directory -Force $tmp | Out-Null
$chrome = $env:ProgramFiles, $env:LOCALAPPDATA | ForEach-Object { "$_\Google\Chrome\Application\chrome.exe" } | Where-Object { Test-Path $_ } | Select-Object -First 1
$chromeArgs = "--user-data-dir=`"$tmp\chrome`" --no-first-run --no-default-browser-check --force-renderer-accessibility --disable-features=CalculateNativeWinOcclusion --app=file:///$($PSScriptRoot.Replace('\', '/'))/mock.html"
$script:bad = 0

function Show-Result($title, $file) {
    "--- $title"
    if (-not (Test-Path $file)) { '結果がない'; $script:bad++; return }
    $lines = @(Get-Content $file -Encoding utf8)
    $lines
    if (-not ($lines -match '^ok ') -or ($lines -match '^(FAIL|ERROR)')) { $script:bad++ }
}
function Save-Screen($name) {
    if (-not $env:GITHUB_ACTIONS) { return }
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
    $i = New-Object Drawing.Bitmap $b.Width, $b.Height
    [Drawing.Graphics]::FromImage($i).CopyFromScreen(0, 0, 0, 0, $i.Size)
    New-Item -ItemType Directory -Force "$root\dist\shots" | Out-Null
    $i.Save("$root\dist\shots\$name.png")
}
# 実行ファイルの試験があればそれを、無ければ AutoHotkey でスクリプトを動かす
function Start-Test($name, $out) {
    if (Test-Path "$Dist\tests\$name.exe") { return Start-Process "$Dist\tests\$name.exe" "`"$out`"" -PassThru }
    $ahk = "$env:ProgramFiles\AutoHotkey\v2\AutoHotkey64.exe", "$env:LOCALAPPDATA\Programs\AutoHotkey\v2\AutoHotkey64.exe" | Where-Object { Test-Path $_ } | Select-Object -First 1
    Start-Process $ahk "/ErrorStdOut `"$PSScriptRoot\$name.ahk`" `"$out`"" -PassThru
}

foreach ($part in $Parts) {
    $out = "$tmp\$part.txt"; $app = $null; $helpers = @()
    if ($part -eq 'background' -and -not $Real) { Start-Process $chrome $chromeArgs }
    if ($part -notin 'unit', 'background', 'shots', 'settings') {
        $name = $part -replace '-(nouia|copy)$'
        $lines = '[General]', 'ClearSeconds=3', 'Debug=1', "AutoFill=$([int]($part -notin 'flow', 'browser-copy'))", "TestNoUia=$([int]($part -like '*-nouia'))"
        if ($Real) { $lines += "TestUserData=$env:RUNNER_TEMP\real-gpm-$Lang", 'Profile=Default' }
        else { $lines += 'TestTitle=GPM-MOCK-WINDOW', "TestLaunch=`"$chrome`" $chromeArgs" }
        $lines += '[Services]', 'login.exe=testservice', 'flow.exe=testservice', 'multi.exe=multi.com', 'electron.exe=testservice'
        $env:GPMQA_INI = "$tmp\$part.ini"; $env:GPMQA_TEST = '1'; $env:GPMQA_PART = $part
        [IO.File]::WriteAllLines($env:GPMQA_INI, $lines)
        if ($part -like 'browser*') {
            $env:GPMQA_EDGE = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
            $cert = New-SelfSignedCertificate -DnsName 'login.testservice.com', 'testservice.example.net' -CertStoreLocation Cert:\CurrentUser\My
            Export-PfxCertificate $cert "$tmp\test.pfx" -Password (ConvertTo-SecureString test -AsPlainText -Force) | Out-Null
            $helpers += Start-Process node "`"$PSScriptRoot\login-page.mjs`" `"$tmp\test.pfx`"" -PassThru -WindowStyle Hidden
        }
        if ($part -eq 'electron') {
            cmd /c "npm install --silent --no-save --prefix `"$tmp`" electron@38.0.0 2>&1"
            node "$tmp\node_modules\electron\install.js"
            $env:GPMQA_ELECTRON = "`"$tmp\node_modules\electron\dist\electron.exe`" `"$PSScriptRoot\electron-app.js`""
        }
        $app = Start-Process "$Dist\GpmQuickAccess.exe" "`"$env:GPMQA_INI`"" -PassThru
        $env:GPMQA_PID = $app.Id
        Start-Sleep -Seconds 1
    } else { $name = $part }
    $t = Start-Test $name $out
    if (-not $t.WaitForExit(150000)) { "${part}: 時間切れ"; Save-Screen "$part-timeout"; $t.Kill() }
    Show-Result $part $out
    if ($script:bad) { Save-Screen $part }
    foreach ($p in @($app) + $helpers) { if ($p -and -not $p.HasExited) { $p.Kill() } }
    if (Test-Path "$tmp\debug.log") {
        "--- $part の動作の記録"
        $log = Get-Content "$tmp\debug.log" -Encoding utf8
        $log
        # 記録に、ID やパスワードやサービス名が書かれていないこと
        if ($log -match 'dummy|secret|testservice|multi|first-user|second-user|GPM-|Sign in|example\.net|other\.com') { 'FAIL 記録に書いてはいけないものがある'; $script:bad++ }
        Remove-Item "$tmp\debug.log"
    }
    # この試験で開いた Chrome だけを閉じる
    if (-not $Real) { Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" | Where-Object { $_.CommandLine -like "*gpm-quick-access-test-$PID*" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue } }
}
Start-Sleep -Milliseconds 500
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
exit $script:bad
