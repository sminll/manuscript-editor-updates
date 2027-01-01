# All data synthetic. Test partial retry, interruption after paid response, strict review, target allocation.
$ErrorActionPreference='Stop'
$body=[IO.File]::ReadAllText((Join-Path (Split-Path $PSScriptRoot -Parent) 'src/app.ps1'))
. ([ScriptBlock]::Create($body.Substring(0,$body.IndexOf('if($Mode -eq ''Worker'')'))))
function Assert([bool]$ok,[string]$message){if(!$ok){throw $message};Write-Host "PASS $message"}
$dir=Join-Path ([IO.Path]::GetTempPath()) ('ame130_'+[Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($dir)|Out-Null
$settings=Default-Settings
$rows=@(0..4|ForEach-Object {[pscustomobject]@{id="Contents/section0.xml:$_";text="규격 차압은 $(100+$_) Pa이며 설정값을 계속 유지한다. 이 설명은 앞의 설명을 그대로 반복한다.";context='1.1 차압 유지';hierarchy='제1장 > 1.1 차압 유지';chars=65}})
$script:edits=0;$script:reviews=0;$script:failOnce=$true;$script:waitOnce=$true;$script:counts=@()
function Claude-Json([string]$prompt,$settings,$app,[string]$path,[string]$stage='other'){
 if($stage -eq 'edit'){
  $script:edits++;$data=ConvertFrom-Json ($prompt.Substring($prompt.IndexOf("입력 JSON:")+8).Trim())
  $script:counts+=@($data.items.Count)
  Assert ($data.contexts.Count -eq 1) 'repeated heading context serialized once'
  # Assert outputs inside this stub must not leak into a return object.
  $out=@();foreach($r in $data.items){
   $t=$r.text.Replace(' 이 설명은 앞의 설명을 그대로 반복한다.','')
   if($script:failOnce -and $r.text.Contains('102 Pa')){$t=$t.Replace('102 Pa','103 Pa')}
   if($r.text.Contains('104 Pa')){$out+=,[pscustomobject]@{id=$r.id;keep=$true}}else{$out+=,[pscustomobject]@{id=$r.id;text=$t}}
  }
  $script:failOnce=$false
  return [pscustomobject]@{items=$out}
 }
 if($stage -eq 'review'){
  $script:reviews++
  if($script:waitOnce){$script:waitOnce=$false;throw 'usage limit reached'}
  $pairs=@(ConvertFrom-Json ($prompt.Substring($prompt.IndexOf("검토 JSON:")+8).Trim()))
  Assert (@($pairs|Where-Object {$_.edited -ceq $_.source}).Count -eq 0) 'unchanged paragraphs not sent for review'
  return [pscustomobject]@{passed=$true;failedIds=@();issues=@()}
 }
 throw "unexpected call $stage"
}
try{
 $p=Join-Path $dir 'chunk_0000.json.partial.json'
 $caught=$false;try{$null=Hx-Edit $rows $settings $null 0.6 $dir '기술서 평서형' $p}catch{$caught=Is-Transient $_.Exception.Message}
 Assert $caught 'rate limit interrupts safely after edit'
 $j=Read-Json $p;Assert ($j.stage -eq 'review' -and @($j.pending).Count -eq 3 -and @($j.accepted).Count -eq 1) 'paid response and unchanged row persisted before review'
 $r=Hx-Edit $rows $settings $null 0.6 $dir '기술서 평서형' $p
 Assert (!$r.fallback -and $r.items.Count -eq 5 -and $script:edits -eq 2 -and ($script:counts -join ',') -eq '5,1') 'resume reviews saved candidates and retries only one rejected paragraph'
 Assert ($r.items[4].text -ceq $rows[4].text -and $r.items[2].text.Contains('102 Pa')) 'valid original and numeric facts preserved'
 $before=$script:edits;$r2=Hx-Edit $rows $settings $null 0.6 $dir '기술서 평서형' $p
 Assert ($script:edits -eq $before -and !$r2.fallback) 'completed partial journal needs zero additional edits'
 $t=Hx-PlanTargets $rows 0.5;Assert (@($rows|Where-Object {$t[$_.id] -lt ($_.chars*.44)}).Count -eq 0) 'safety-related target floor'
 $profile=Hx-CompactPayload $rows $t;Assert ($profile.contexts.Count -eq 1 -and $profile.items.Count -eq 5) 'compact envelope preserves mapping'
 $cp=Join-Path $dir 'chunk_0000.json';Save-Json $cp $r
 Assert ((Hx-LoadCheckpoint $cp $rows $settings).items.Count -eq 5) 'legacy checkpoint shape remains readable'
}finally{Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue}
Write-Host 'All optimization tests passed'
