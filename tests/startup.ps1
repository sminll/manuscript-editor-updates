# CI only: exercise the signed release executable twice, not just its source.
$ErrorActionPreference='Stop'
if($env:CI -ne 'true'){throw 'CI only; do not run on a manuscript PC.'}
$repo=Split-Path $PSScriptRoot -Parent
$app=Join-Path $repo 'src/app.ps1'
$body=[IO.File]::ReadAllText($app)
$cut=$body.IndexOf('if($Mode -eq ''Worker'')')
if($cut -le 0){throw 'Unexpected source layout'}
. ([ScriptBlock]::Create($body.Substring(0,$cut)))
$manifest=Get-Content -LiteralPath (Join-Path $repo 'release.json') -Raw | ConvertFrom-Json
if($manifest.version -ne '1.2.5'){throw 'Wrong release version'}
# Verify with the public key in the actual source.
# The source prefix has the same key; Verify-Manifest is declared later in app.ps1.
$rsa=New-Object Security.Cryptography.RSACryptoServiceProvider
try{
 $rsa.FromXmlString($script:PubKey)
 $message=[string]$manifest.version+[char]10+[string]$manifest.sha256+[char]10+[string]$manifest.file
 if(!$rsa.VerifyData([Text.Encoding]::UTF8.GetBytes($message),'SHA256',[Convert]::FromBase64String($manifest.signature))){throw 'RSA signature verification failed'}
}finally{$rsa.Dispose()}
$exe=Join-Path $repo $manifest.file
if((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash.ToLowerInvariant() -ne $manifest.sha256){throw 'EXE SHA256 mismatch'}
Write-Host 'PASS signed executable SHA256 and RSA'
# Establish the existing app.json scenario; leave data in place between launches.
$cfg=Default-App
$cfg.autoUpdate=$false
Save-Json $script:AppFile $cfg
$status=Join-Path $script:Root 'startup_status.json'
$log=Join-Path $script:Root 'startup_error.log'
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class EditorCiWindow {
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
 [DllImport("user32.dll", SetLastError=true)] public static extern bool PostMessage(IntPtr hwnd, uint msg, IntPtr wp, IntPtr lp);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
}
'@
foreach($run in 1,2){
 $start=Get-Date
 $p=Start-Process -FilePath $exe -PassThru
 $st=$null;$child=$null;$opened=$false
 try{
   for($i=0;$i -lt 60;$i++){
     Start-Sleep -Seconds 1
     if($p.HasExited){throw "run $run launcher exited early: $($p.ExitCode)"}
     try{$st=Read-Json $status}catch{$st=$null}
     if($st -and $st.version -eq '1.2.5' -and [DateTime]::Parse($st.updated) -ge $start.AddSeconds(-1)){
       if($st.stage -eq 'failed'){throw ('start failure: '+(Get-Content -LiteralPath $log -Raw))}
       if($st.stage -eq 'window_opened' -and $st.pid -gt 0){
         $child=Get-Process -Id $st.pid -ErrorAction Stop
         $hwnd=[IntPtr]([long]$st.windowHandle)
         [uint32]$actualPid=0
         $null=[EditorCiWindow]::GetWindowThreadProcessId($hwnd,[ref]$actualPid)
         if($actualPid -ne [uint32]$child.Id){throw 'Window handle does not belong to the editor'}
         if(!$st.visible -or ![EditorCiWindow]::IsWindowVisible($hwnd)){throw 'Window not actually visible'}
         $opened=$true;break
       }
     }
   }
   if(!$opened){throw "run $run did not open; last stage: $($st.stage)"}
   Write-Host "PASS run $run signed EXE opened a visible WinForms window"
   if(![EditorCiWindow]::PostMessage($hwnd,0x0010,[IntPtr]::Zero,[IntPtr]::Zero)){throw 'WM_CLOSE failed'}
   if(!$p.WaitForExit(20000)){throw 'Launcher did not exit after closing the UI'}
   if($p.ExitCode -ne 0){throw "Launcher exit code $($p.ExitCode)"}
   $closed=Read-Json $status
   if($closed.stage -ne 'closed'){throw "Unexpected final status: $($closed.stage)"}
   Write-Host "PASS run $run closed normally and saved state"
 }finally{
   # CI-only cleanup, scoped to the processes this test started.
   if(!$p.HasExited){$p.Kill();$p.WaitForExit()}
   if($child -and !$child.HasExited){$child.Kill();$child.WaitForExit()}
 }
}
exit 0

# Release verification follows the same workflow trigger as PR #2.
