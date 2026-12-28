# 実行ファイル、インストーラー、持ち運び用の zip を dist に作る。GitHub の Windows で動かす。
# 使う道具は版とハッシュ値を決めて取ってくる
param([switch]$SkipInstaller)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$root = Split-Path $PSScriptRoot; $dist = "$root\dist"; $tools = "$dist\tools"
Remove-Item $dist -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $tools, "$dist\tests" | Out-Null

function Get-Tool($repo, $tag, $file, $hash) {
    $zip = "$tools\$file"
    Invoke-WebRequest "https://github.com/$repo/releases/download/$tag/$file" -OutFile $zip -UseBasicParsing
    if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $hash) { throw "$file の中身が決めたものと違います" }
    $dir = "$tools\$([IO.Path]::GetFileNameWithoutExtension($file))"
    Expand-Archive $zip $dir
    $dir
}
$ahk = Get-Tool 'AutoHotkey/AutoHotkey' 'v2.0.32' 'AutoHotkey_2.0.32.zip' '384a4c125e8d7b5b77ddbd5a593ec761d3e9e96e97a95931cf56e9a077fda114'
$compiler = Get-Tool 'AutoHotkey/Ahk2Exe' 'Ahk2Exe1.1.37.02a2' 'Ahk2Exe1.1.37.02a2.zip' 'c29b8c3a5124850d79fc9e66e2ca79677c377d7f31631ad3022ba159c5d9e3be'

function Build-Exe($in, $out) {
    $p = Start-Process "$compiler\Ahk2Exe.exe" "/in `"$in`" /out `"$out`" /base `"$ahk\AutoHotkey64.exe`" /icon `"$PSScriptRoot\icon.ico`" /silent verbose" -Wait -PassThru -NoNewWindow
    if ($p.ExitCode -or -not (Test-Path $out)) { throw "$in を実行ファイルにできませんでした（$($p.ExitCode)）" }
}
$version = [regex]::Match((Get-Content "$root\GpmQuickAccess.ahk" -Raw -Encoding utf8), 'APP_VERSION := "(.+?)"').Groups[1].Value
Build-Exe "$root\GpmQuickAccess.ahk" "$dist\GpmQuickAccess.exe"
$made = (Get-Item "$dist\GpmQuickAccess.exe").VersionInfo
if ($made.FileVersion -ne $version) { throw "版の番号が合いません: $($made.FileVersion) / $version" }
foreach ($t in 'background', 'login', 'choose', 'flow', 'browser', 'settings', 'shots', 'window') { Build-Exe "$root\tests\$t.ahk" "$dist\tests\$t.exe" }
Copy-Item "$dist\tests\window.exe" "$dist\tests\multi.exe"
Move-Item "$dist\tests\window.exe" "$dist\tests\learn.exe"

# 配るもの一式
$pack = "$dist\GpmQuickAccess"
New-Item -ItemType Directory $pack | Out-Null
Copy-Item "$dist\GpmQuickAccess.exe", "$root\README.md", "$root\README.en.md", "$root\SECURITY.md", "$root\CHANGELOG.md", "$root\THIRD-PARTY.md" $pack
if (Test-Path "$root\LICENSE") { Copy-Item "$root\LICENSE" $pack }
Copy-Item "$ahk\license.txt" "$pack\AutoHotkey-license.txt"
Compress-Archive "$pack\*" "$dist\GpmQuickAccess-$version-portable.zip"
if (-not $SkipInstaller) {
    & "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" /Qp "/DVersion=$version" "$PSScriptRoot\installer.iss"
    if ($LASTEXITCODE) { throw 'インストーラーを作れませんでした' }
}
Get-ChildItem $dist -File | Where-Object Name -match 'setup|portable' | Get-FileHash -Algorithm SHA256 |
    ForEach-Object { "$($_.Hash.ToLower())  $(Split-Path $_.Path -Leaf)" } | Set-Content "$dist\SHA256SUMS.txt" -Encoding ascii
Get-Content "$dist\SHA256SUMS.txt"
