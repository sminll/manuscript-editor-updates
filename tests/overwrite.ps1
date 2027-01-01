# Regression test: saving over an existing file must work in Windows PowerShell 5.1.
# Loads only the engine functions from src/app.ps1. Hancom Office and Claude are not needed.
$ErrorActionPreference = 'Stop'
$app = Join-Path (Split-Path $PSScriptRoot -Parent) 'src/app.ps1'
$body = [IO.File]::ReadAllText($app)
$cut = $body.IndexOf('if($Mode -eq ''Worker'')')
if ($cut -le 0) { throw 'Unexpected app.ps1 layout' }
. ([ScriptBlock]::Create($body.Substring(0, $cut)))

$dir = Join-Path ([IO.Path]::GetTempPath()) ('ame_test_' + [Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($dir) | Out-Null
$failed = 0
function Test-Case([string]$name, [scriptblock]$code) {
    try { & $code; Write-Host "PASS  $name" }
    catch { $script:failed++; Write-Host "FAIL  $name : $($_.Exception.Message)" }
}
function Assert-Equal($actual, $expected) {
    if ($actual -cne $expected) { throw "expected '$expected' but got '$actual'" }
}
function New-TestHwpx([string]$path, [string]$text) {
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::Open($path, [IO.Compression.ZipArchiveMode]::Create)
    try {
        $parts = [ordered]@{
            'Contents/header.xml'   = '<head/>'
            'Contents/section0.xml' = '<sec xmlns:hp="http://www.hancom.co.kr/hwpml/2011/paragraph"><hp:p paraPrIDRef="0"><hp:run><hp:t>' + $text + '</hp:t></hp:run></hp:p></sec>'
        }
        foreach ($name in $parts.Keys) {
            $w = New-Object IO.StreamWriter($zip.CreateEntry($name).Open())
            try { $w.Write($parts[$name]) } finally { $w.Dispose() }
        }
    } finally { $zip.Dispose() }
}
try {
    Test-Case 'Save-Json overwrites an existing settings file' {
        $p = Join-Path $dir 'app.json'
        Save-Json $p ([pscustomobject]@{ value = 1 })
        Save-Json $p ([pscustomobject]@{ value = 2 })
        Assert-Equal ([int](Read-Json $p).value) 2
        if (@(Get-ChildItem -LiteralPath $dir -Filter '*.tmp.*').Count) { throw 'temporary file left behind' }
    }
    Test-Case 'Save-Result replaces a result and keeps the old one in history' {
        $src = Join-Path $dir 'src.hwpx'; $dest = Join-Path $dir 'out/result.hwpx'; $history = Join-Path $dir 'history'
        [IO.File]::WriteAllText($src, 'first'); Save-Result $src $dest $history
        [IO.File]::WriteAllText($src, 'second'); Save-Result $src $dest $history
        Assert-Equal ([IO.File]::ReadAllText($dest)) 'second'
        $old = @(Get-ChildItem -LiteralPath $history -File)
        Assert-Equal $old.Count 1
        Assert-Equal ([IO.File]::ReadAllText($old[0].FullName)) 'first'
    }
    Test-Case 'Hx-Write overwrites an existing HWPX' {
        $src = Join-Path $dir 'in.hwpx'; $dest = Join-Path $dir 'edited.hwpx'
        New-TestHwpx $src 'sample'
        $null = Hx-Write $src $dest @{}
        $null = Hx-Write $src $dest @{}
        Assert-Equal (Hx-Scan $dest).text 'sample'
    }
} finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
if ($failed) { Write-Host "$failed test(s) failed"; exit 1 }
Write-Host 'All tests passed'
exit 0
