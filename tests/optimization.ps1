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
  $script:counts+=@($data.p.Count)
  Assert ($data.h.Count -eq 1) 'repeated heading context serialized once'
  # Assert outputs inside this stub must not leak into a return object.
  $out=@();foreach($raw in $data.p){$r=[pscustomobject]@{id=[string]$raw[0];text=[string]$raw[3]}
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
  $review=ConvertFrom-Json ($prompt.Substring($prompt.IndexOf("검토 JSON:")+8).Trim());$pairs=@($review.p|ForEach-Object {[pscustomobject]@{source=[string]$_[2];edited=[string]$_[3]}})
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
 $envelope=Hx-CompactPayload $rows $t;Assert ($envelope.h.Count -eq 1 -and $envelope.p.Count -eq 5) 'compact envelope preserves mapping'
 $cp=Join-Path $dir 'chunk_0000.json';Save-Json $cp $r
 Assert ((Hx-LoadCheckpoint $cp $rows $settings).items.Count -eq 5) 'legacy checkpoint shape remains readable'
 $many=@(0..59|ForEach-Object {[pscustomobject]@{id="p$_";text='반복 설명을 줄여 문장의 의미를 유지해야 한다.';context='1.1 본문';chars=45}})
 $fresh=Join-Path $dir 'fresh';$legacy=Join-Path $dir 'legacy';[IO.Directory]::CreateDirectory($fresh)|Out-Null;[IO.Directory]::CreateDirectory($legacy)|Out-Null
 Save-Json (Join-Path $legacy 'chunks.json') @('old')
 $old=@(Hx-Batches $many 6500);$oldPlan=@(Hx-WorkerBatches $many 6500 $legacy);$newPlan=@(Hx-WorkerBatches $many 6500 $fresh)
 Assert ($old.Count -eq 3 -and $oldPlan.Count -eq $old.Count -and $newPlan.Count -lt $old.Count) 'legacy batch boundaries retained; new low-risk groups use fewer requests'
 $again=@(Hx-WorkerBatches $many 6500 $fresh)
 Assert ((@($again|ForEach-Object {$_.rows.id}) -join '|') -ceq (@($many.id) -join '|') -and $again.Count -eq $newPlan.Count) 'dynamic plan persists exact paragraph order and boundaries'
 $m=@{};$targets2=@{};foreach($r in $many){$m[$r.id]=$r.text*8;$targets2[$r.id]=45}
 $selected=Hx-TightPlan $many $m $targets2 70 100
 Assert ($selected.Count -gt 0 -and $selected.Count -le 21) 'extra compression chooses bounded subset'


 $v130=Join-Path $dir 'v130';[IO.Directory]::CreateDirectory($v130)|Out-Null
 $oldGroups=@([pscustomobject]@{ids=@($many[0..31].id)},[pscustomobject]@{ids=@($many[32..59].id)})
 $oldKey=Hash-Text ('6500|'+($many.id -join '|'))
 $oldPath=Join-Path $v130 'batch_plan130.json';Save-Json $oldPath ([pscustomobject]@{key=$oldKey;legacy=$false;groups=$oldGroups})
 $oldHash=(Get-FileHash -LiteralPath $oldPath).Hash;$resumed=@(Hx-WorkerBatches $many 6500 $v130)
 Assert ($resumed.Count -eq 2 -and $resumed[0].rows.Count -eq 32 -and (Get-FileHash $oldPath).Hash -eq $oldHash) 'v1.3.0 saved plan is unchanged'
 # Seed an actual v1.3.0 partial using its exact unchanged key schema.
 $legacyTargets=Hx-PlanTargets $rows 0.6
 $legacyKey=Hash-Text ((ConvertTo-Json -InputObject @($rows|ForEach-Object {@([string]$_.id,[string]$_.text,[string]$_.context,[int]$legacyTargets[$_.id])}) -Depth 10 -Compress)+"|"+(ConvertTo-Json -InputObject @('130',[bool]$settings.review,$settings.mode,$settings.style,$settings.tone,$settings.ending,$settings.audience,$settings.strength,$settings.protected,$settings.model,$settings.sample) -Compress))
 $legacyPartial=Join-Path $v130 'chunk_0000.json.partial.json'
 $ap=@($rows[0..3]|ForEach-Object {[pscustomobject]@{id=$_.id;text=$_.text}})
 $pn=@([pscustomobject]@{id=$rows[4].id;text=$rows[4].text.Replace(' 이 설명은 앞의 설명을 그대로 반복한다.','')})
 Save-Json $legacyPartial ([pscustomobject]@{key=$legacyKey;accepted=$ap;pending=$pn;pass=0;stage='review'})
 $before=$script:edits;$rb=$script:reviews;$legacyResult=Hx-Edit $rows $settings $null 0.6 $dir 'legacy profile' $legacyPartial $legacyTargets
 Assert (!$legacyResult.fallback -and $script:edits -eq $before -and $script:reviews -eq ($rb+1) -and $legacyResult.items[0].text -ceq $rows[0].text) 'v1.3.0 pending journal resumes review without resending edit'
 # Duplicate rows may only reuse the same context, hierarchy, target and style after review.
 $dups=@(0..3|ForEach-Object {[pscustomobject]@{id="d$_";text=$rows[0].text;context='1.1 차압 유지';hierarchy='제1장 > 1.1 차압 유지';chars=65}})
 $dups[2].hierarchy='제2장 > 1.1 차압 유지';$dt=@{d0=40;d1=40;d2=40;d3=50}
 $dd=Join-Path $dir 'dups';[IO.Directory]::CreateDirectory($dd)|Out-Null
 $before=$script:edits;$rb=$script:reviews;$dr=Hx-Edit $dups $settings $null 0.6 $dir 'duplicate test' (Join-Path $dd 'one.partial.json') $dt
 Assert (!$dr.fallback -and $dr.memoReused -eq 1 -and $script:counts[-1] -eq 3 -and $script:edits -eq ($before+1) -and $script:reviews -eq ($rb+1)) 'only identical approved duplicate is reused; other hierarchy or target is edited and reviewed'
 $copy=[pscustomobject]@{id='d4';text=$dups[0].text;context=$dups[0].context;hierarchy=$dups[0].hierarchy;chars=65}
 $before=$script:edits;$rb=$script:reviews;$cached=Hx-Edit @($copy) $settings $null 0.6 $dir 'duplicate test' (Join-Path $dd 'two.partial.json') @{d4=40}
 Assert (!$cached.fallback -and $cached.memoReused -eq 1 -and $script:edits -eq $before -and $script:reviews -eq $rb) 'approved identical result reused across batches on disk'
 $changeStyle=Hx-Edit @($copy) $settings $null 0.6 $dir 'different style' (Join-Path $dd 'three.partial.json') @{d4=40}
 Assert (!$changeStyle.fallback -and $script:edits -eq ($before+1)) 'style profile change forbids memo reuse'
 $before=$script:edits;$keep=Hx-Edit @($copy) $settings $null 1 $dir 'duplicate test' (Join-Path $dd 'four.partial.json') @{d4=65}
 Assert (!$keep.fallback -and $keep.localKept -eq 1 -and $keep.items[0].text -ceq $copy.text -and $script:edits -eq $before) 'only no-reduction target is kept locally without changing content'

}finally{Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue}
Write-Host 'All optimization tests passed'
