# 配るものを、AutoHotkey が無い Windows で、入れて・動かして・消すところまで確かめる
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
if (-not $env:GITHUB_ACTIONS) { throw 'GitHub の Windows でだけ流します' }
$dist = "$(Split-Path $PSScriptRoot)\dist"; $script:bad = 0
function Check($name, $ok) { if ($ok) { "ok   $name" } else { "FAIL $name"; $script:bad++ } }
function Get-App { Get-Process GpmQuickAccess -ErrorAction SilentlyContinue }
function Get-Count { @(Get-App).Count }
function Wait-For([scriptblock]$fn) { foreach ($i in 1..50) { if (& $fn) { return $true }; Start-Sleep -Milliseconds 200 }; $false }
$app = "$env:LOCALAPPDATA\Programs\GpmQuickAccess\GpmQuickAccess.exe"
$link = "$([Environment]::GetFolderPath('Startup'))\GpmQuickAccess.lnk"
$setup = (Get-ChildItem "$dist\*-setup.exe").FullName

$ahk = @(Get-Command AutoHotkey*.exe -ErrorAction SilentlyContinue).Count + @("$env:ProgramFiles\AutoHotkey", "$env:LOCALAPPDATA\Programs\AutoHotkey" | Where-Object { Test-Path $_ }).Count
Check 'この Windows に AutoHotkey は無い' ($ahk -eq 0)
foreach ($f in $setup, (Get-ChildItem "$dist\*-portable.zip").FullName) { Check "ハッシュ値が合う $(Split-Path $f -Leaf)" ((Get-Content "$dist\SHA256SUMS.txt") -contains "$((Get-FileHash $f).Hash.ToLower())  $(Split-Path $f -Leaf)") }

Start-Process $setup '/VERYSILENT /SUPPRESSMSGBOXES /TASKS=startup' -Wait
Check '入る' (Test-Path $app)
Check '自動起動が登録される' (Test-Path $link)
Start-Process explorer.exe "`"$link`""
Check '自動起動のショートカットから動く' (Wait-For { (Get-Count) -eq 1 })
Check '初回は設定ファイルができる' (Wait-For { Test-Path "$env:APPDATA\GpmQuickAccess\config.ini" })
$first = @(Get-App)[0].Id
Start-Process $app
Check '2つ目を動かすと入れ替わる' (Wait-For { (Get-Count) -eq 1 -and @(Get-App)[0].Id -ne $first })
Start-Sleep 1
Add-Content "$env:APPDATA\GpmQuickAccess\config.ini" "mark.exe=mark"
Start-Process $setup '/VERYSILENT /SUPPRESSMSGBOXES' -Wait
$left = @(Get-CimInstance Win32_Process -Filter "Name='GpmQuickAccess.exe'" | ForEach-Object { "$($_.ProcessId) $($_.CreationDate.ToString('HH:mm:ss.fff')) $($_.CommandLine)" })
Check "入れ直すと、動いていたものは終わる $left" ($left.Count -eq 0)
Check '入れ直しても自動起動は残る' (Test-Path $link)
Check '入れ直しても設定は残る' ((Get-Content "$env:APPDATA\GpmQuickAccess\config.ini") -contains 'mark.exe=mark')
Start-Process $setup '/VERYSILENT /SUPPRESSMSGBOXES /TASKS=""' -Wait
Check '自動起動のチェックを外して入れ直すと、切れる' (-not (Test-Path $link))
Start-Process $setup '/VERYSILENT /SUPPRESSMSGBOXES' -Wait
Check '自動起動を切ってあれば、入れ直しても切れたまま' (-not (Test-Path $link))
Start-Process $app; Wait-For { (Get-Count) -eq 1 } | Out-Null; Start-Sleep 1
Start-Process "$(Split-Path $app)\unins000.exe" '/VERYSILENT /SUPPRESSMSGBOXES' -Wait
Check '消すと、動いていたものも終わる' (Wait-For { (Get-Count) -eq 0 })
Check '消したあとに何も残らない' (Wait-For { -not (Test-Path $app) -and -not (Test-Path "$env:APPDATA\GpmQuickAccess") -and -not (Test-Path $link) -and -not (Test-Path "$([Environment]::GetFolderPath('Programs'))\GPM Quick Access.lnk") })

$portable = "$env:RUNNER_TEMP\portable"
Expand-Archive (Get-ChildItem "$dist\*-portable.zip").FullName $portable
$p = Start-Process "$portable\GpmQuickAccess.exe" -PassThru
Check 'zip を広げただけで動き、設定ファイルができる' (Wait-For { Test-Path "$env:APPDATA\GpmQuickAccess\config.ini" })
Start-Process "$portable\GpmQuickAccess.exe" '/exit' -Wait
Remove-Item "$env:APPDATA\GpmQuickAccess" -Recurse
Set-Content "$portable\config.ini" "[General]`nLanguage=en"
$p = Start-Process "$portable\GpmQuickAccess.exe" -PassThru; Start-Sleep 2
Check '隣の config.ini で動く' (-not $p.HasExited)
Check '隣に config.ini があれば、ほかの場所に書かない' (-not (Test-Path "$env:APPDATA\GpmQuickAccess"))
Start-Process "$portable\GpmQuickAccess.exe" '/exit' -Wait
Check '/exit で終わる' (Wait-For { $p.HasExited })
exit $script:bad
