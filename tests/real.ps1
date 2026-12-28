# 本物の GPM の画面を偽のアカウントで用意して、試験を流す。GitHub の Windows でだけ使う
param([string]$Lang = 'ja', [string[]]$Parts = @('background', 'login', 'flow'))
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
if (-not $env:GITHUB_ACTIONS) { throw 'GitHub の Windows でだけ流します' }
"Chrome $((Get-Item "$env:ProgramFiles\Google\Chrome\Application\chrome.exe").VersionInfo.ProductVersion) $Lang"
# Windows のパスワードが空だと、Chrome は本人確認を求めない。使い捨ての Windows なので、空にしておく
net accounts /minpwlen:0 | Out-Null
$inf = "$env:RUNNER_TEMP\policy.inf"
secedit /export /cfg $inf | Out-Null
(Get-Content $inf) -replace 'PasswordComplexity = 1', 'PasswordComplexity = 0' | Set-Content $inf
secedit /configure /db "$env:RUNNER_TEMP\policy.sdb" /cfg $inf /areas SECURITYPOLICY | Out-Null
net user $env:USERNAME '""' | Out-Null
$i = New-Object Diagnostics.ProcessStartInfo 'node', "`"$PSScriptRoot\real-gpm.mjs`" $Lang"
$i.UseShellExecute = $false; $i.RedirectStandardInput = $true; $i.RedirectStandardOutput = $true
$node = [Diagnostics.Process]::Start($i)
do { $line = $node.StandardOutput.ReadLine(); $line } while ($null -ne $line -and $line -notmatch '^(ready|not installed)')
if ($line -ne 'ready') { exit 1 }
& "$PSScriptRoot\run.ps1" -Parts $Parts -Real -Lang $Lang
$code = $LASTEXITCODE
$node.StandardInput.Close()
if (-not $node.WaitForExit(5000)) { $node.Kill() }
exit $code
