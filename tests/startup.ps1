# Starts the editor twice in a row and checks that its window opens both times.
# It writes to the real app folder and force-closes the editor, so it runs only on CI.
$ErrorActionPreference = 'Stop'
if ($env:CI -ne 'true') { throw 'CI only: this test uses the real app data folder.' }
$app = Join-Path (Split-Path $PSScriptRoot -Parent) 'src/app.ps1'
$body = [IO.File]::ReadAllText($app)
. ([ScriptBlock]::Create($body.Substring(0, $body.IndexOf('if($Mode -eq ''Worker'')'))))
$status = Join-Path $script:Root 'startup_status.json'
$log = Join-Path $script:Root 'startup_error.log'
$exe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
foreach ($run in 1, 2) {
    $p = Start-Process -FilePath $exe -PassThru -ArgumentList @('-NoLogo', '-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $app + '"'))
    $opened = $false; $st = $null
    try {
        for ($i = 0; $i -lt 60; $i++) {
            Start-Sleep -Seconds 1
            if (Test-Path -LiteralPath $log) { throw ("run $run failed: " + [IO.File]::ReadAllText($log)) }
            try { $st = Read-Json $status } catch { $st = $null }
            if ($st -and $st.pid -eq $p.Id -and $st.stage -eq 'window_opened') { $opened = $true; break }
            if ($p.HasExited) { throw "run $run exited early with code $($p.ExitCode)" }
        }
        if (!$opened) { throw "run $run did not open a window; last stage: $($st.stage)" }
        if (!$st.visible) { throw "run ${run}: window reported as not visible" }
        Write-Host "PASS  run $run opened its window"
    } finally { if (!$p.HasExited) { $p.Kill(); $p.WaitForExit() } }
}
exit 0
