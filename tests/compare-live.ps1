# Optional LOCAL-only A/B test. Requires Claude account consent; never upload manuscripts or CSV.
param([Parameter(Mandatory=$true)][string[]]$Sources,[ValidateRange(4,96)][int]$RowsPerFile=8,[string]$ProjectSettingsPath='',[switch]$ConfirmLiveClaude)
$ErrorActionPreference='Stop'
if(!$ConfirmLiveClaude){throw '실제 Claude 구독 사용량이 소모됩니다. 저자 동의 후 -ConfirmLiveClaude를 지정하세요.'}
if($Sources.Count -ne 2){throw '서로 다른 HWPX 원고 두 개를 지정하세요.'}
$paths=@($Sources|ForEach-Object {(Get-Item -LiteralPath $_ -ErrorAction Stop).FullName})
if(@($paths|Sort-Object -Unique).Count -ne 2 -or @($paths|Where-Object {[IO.Path]::GetExtension($_) -ine '.hwpx'}).Count){throw '서로 다른 HWPX 두 개가 필요합니다.'}
$root=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'AI원고편집기'
$oldPath=Join-Path $root 'runtime_1.3.0.ps1';$newPath=Join-Path $root 'runtime_1.4.0.ps1'
foreach($p in @($oldPath,$newPath)){if(!(Test-Path -LiteralPath $p -PathType Leaf)){throw "필요한 로컬 런타임 없음: $p (해당 버전 EXE를 먼저 실행해야 합니다.)"}}
foreach($lock in @(Get-ChildItem -LiteralPath (Join-Path $root 'projects') -Filter 'worker.lock' -Recurse -File -ErrorAction SilentlyContinue)){
 try{$handle=[IO.File]::Open($lock.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::None);$handle.Dispose()}catch{throw '기존 자동 편집 작업이 실행 중입니다. 종료 또는 대기 후 비교하세요.'}
}
function Load-Prefix($p){$body=[IO.File]::ReadAllText($p);$cut=$body.IndexOf('if($Mode -eq ''Worker'')');if($cut -lt 1){throw '런타임 구조 불일치'};return $body.Substring(0,$cut)}
$newPrefix=Load-Prefix $newPath
$desktop=[Environment]::GetFolderPath('DesktopDirectory')
$out=Join-Path $desktop ('AI 원고 버전 비교_'+(Get-Date -Format 'yyyyMMdd_HHmmss')+'_'+[Guid]::NewGuid().ToString('N').Substring(0,6))
[IO.Directory]::CreateDirectory($out)|Out-Null
$report=@()
foreach($version in @('1.3.0','1.4.0')){
 $prefix=if($version -eq '1.3.0'){Load-Prefix $oldPath}else{$newPrefix}
 . ([ScriptBlock]::Create($prefix))
 if($script:Version -ne $version){throw '런타임 버전 불일치'}
 $app=App-Config;if(!$app.consent){throw '아버지가 앱에서 원고 전송 동의를 먼저 저장해야 합니다.'};$null=Resolve-Claude $app
 $s=Default-Settings
 if($ProjectSettingsPath){$p=Read-Json $ProjectSettingsPath;if(!$p.settings){throw 'project.json 설정 파일 필요'};$s=$p.settings}
 $s.review=$true;$s.model='sonnet';$s.mode='축약 편집';$s.outputFormat='HWPX';$s.useHancom=$false
 $dir=Join-Path $out $version;[IO.Directory]::CreateDirectory($dir)|Out-Null
 $items=@();$ix=0
 foreach($source in $paths){
  $ix++;$scan=Hx-Scan $source;$rows=@($scan.rows);if(!$rows.Count){throw '편집 가능 문단 없음'}
  $sample=@();foreach($pct in @(0.1,0.35,0.6,0.85)){$sample+=Mini $rows[[Math]::Min($rows.Count-1,[int][Math]::Floor($rows.Count*$pct))].text 600}
  $items+=,[pscustomobject]@{file=[pscustomobject]@{volume=1;id=[string]$ix};example=(Mini ($sample -join "`n") 2500);source=$source;rows=$rows}
 }
 $profile=Mini ((@($items|ForEach-Object {$_.example}) -join "`n")+"`n"+$s.sample) 8500
 try{
  foreach($it in $items){
   $beforeUsage=Usage-Summary $dir
   # Deterministically select the same distributed representative rows in both versions.
   $num=[Math]::Min($RowsPerFile,$it.rows.Count);$indices=@();for($i=0;$i -lt $num;$i++){$indices+=[int][Math]::Floor($it.rows.Count*($i+0.5)/$num)}
   $selected=@($indices|ForEach-Object {$it.rows[$_]})
   # Reuse exactly the same profile and source samples across versions to isolate the editor change.
   if($version -eq '1.4.0'){
    $oldStyle=Join-Path (Join-Path $out '1.3.0') 'style130_1.json';$newStyle=Join-Path $dir 'style130_1.json'
    if((Test-Path -LiteralPath $oldStyle) -and !(Test-Path -LiteralPath $newStyle)){Copy-Item -LiteralPath $oldStyle -Destination $newStyle}
   }
   $style=Hx-StyleForChapter $items $it $s $app $dir $true
   $h=(Get-FileHash -LiteralPath $it.source -Algorithm SHA256).Hash
   $testDir=Join-Path $dir ('sample_'+$it.file.id);[IO.Directory]::CreateDirectory($testDir)|Out-Null
   $targets=Hx-PlanTargets $selected 0.5;$batches=@(Hx-WorkerBatches $selected $s.chunkSize $testDir)
   $map=@{};$fallback=$false;$idx=0
   foreach($batch in $batches){$idx++;$r=Hx-Edit @($batch.rows) $s $app 0.5 $dir $style (Join-Path $testDir ("chunk_$idx.partial.json")) $targets
    if($r.fallback){$fallback=$true};foreach($entry in $r.items){$map[$entry.id]=[string]$entry.text}}
   $dest=Join-Path $dir ('샘플_'+$it.file.id+'.hwpx');$w=Hx-Write $it.source $dest $map $s
   $before=0;$after=0;$csv=@();foreach($row in $selected){$t=[string]$map[$row.id];$before+=CharCount $row.text;$after+=CharCount $t;$csv+=,[pscustomobject]@{id=$row.id;source=$row.text;edited=$t;issues=(@(Hx-CheckCandidate $row.text $t $s) -join '; ')}}
   $csv|Export-Csv -LiteralPath (Join-Path $dir ('문단비교_'+$it.file.id+'.csv')) -NoTypeInformation -Encoding UTF8
   $u=Usage-Summary $dir;$same=(Get-FileHash -LiteralPath $it.source -Algorithm SHA256).Hash -eq $h
   if(!$same){throw '원본 해시 불일치'}
   $report+=,[pscustomobject]@{version=$version;file=$it.file.id;rows=$num;changed=$w.changed;fallback=$fallback;batches=$batches.Count;sourceChars=$before;editedChars=$after;headings=$w.headings;originalUnchanged=$same;calls=$u.calls-$beforeUsage.calls;measuredCalls=$u.measured-$beforeUsage.measured;inputChars=$u.inputChars-$beforeUsage.inputChars;outputChars=$u.outputChars-$beforeUsage.outputChars;inputTokens=$u.inputTokens-$beforeUsage.inputTokens;outputTokens=$u.outputTokens-$beforeUsage.outputTokens;cacheRead=$u.cacheRead-$beforeUsage.cacheRead;cacheCreate=$u.cacheCreate-$beforeUsage.cacheCreate;result='구조 통과; 저자 의미/문체 검수 필요'}
   Save-Json (Join-Path $out 'comparison.json') $report
  }
 }catch{
  $report+=,[pscustomobject]@{version=$version;result='중단/미검증';reason=$_.Exception.Message}
  Save-Json (Join-Path $out 'comparison.json') $report
  throw
 }
}
$report|Format-Table version,file,rows,changed,sourceChars,editedChars,calls,measuredCalls,inputTokens,outputTokens
Write-Host "비교 결과: $out (로컬 보관만, 실제 의미/문체는 저자가 대조)"
