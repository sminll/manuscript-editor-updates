# Runs a whole book without Hancom Office: two chapters in, edited chapters and a merged volume out.
# Claude is replaced by a stub. Starting Hancom at any point fails the test.
$ErrorActionPreference = 'Stop'
$app = Join-Path (Split-Path $PSScriptRoot -Parent) 'src/app.ps1'
$body = [IO.File]::ReadAllText($app)
. ([ScriptBlock]::Create($body.Substring(0, $body.IndexOf('if($Mode -eq ''Worker'')'))))
function Hwp-New { throw 'Hancom Office must not be started in unattended mode' }

$dir = Join-Path ([IO.Path]::GetTempPath()) ('ame_unattended_' + [Guid]::NewGuid().ToString('N'))
$project = Join-Path $dir 'project'
[IO.Directory]::CreateDirectory((Join-Path $project 'inputs')) | Out-Null
$utf8 = New-Object Text.UTF8Encoding($false)
function Assert([bool]$ok, [string]$message) { if (!$ok) { throw $message }; Write-Host "PASS  $message" }

# --- Claude stub: drops one redundant sentence from every paragraph and approves the review ---
$stub = Join-Path $dir 'stub.ps1'
[IO.File]::WriteAllText($stub, @'
$in = (New-Object IO.StreamReader([Console]::OpenStandardInput(), [Text.Encoding]::UTF8)).ReadToEnd()
$mark = $in.IndexOf('입력 JSON:')
if ($mark -ge 0) {
    $payload = ConvertFrom-Json $in.Substring($mark + 8).Trim()
    $items = @($payload.p | ForEach-Object { @{ id = [string]$_[0]; text = ([string]$_[3]).Replace(' 이 설명은 앞의 내용을 그대로 반복한다.', '') } })
    $answer = ConvertTo-Json @{ items = $items } -Depth 6 -Compress
} elseif ($in.Contains('"profile"')) { $answer = '{"profile":"기술서 평서형, 원리와 수치, 조건 및 용어 보존"}'
} elseif ($in.Contains('"passed"')) { $answer = '{"passed":true,"failedIds":[],"issues":[]}' }
else { $answer = '{"issues":[]}' }
$bytes = [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json @{ is_error = $false; result = $answer; usage = @{input_tokens=123; output_tokens=45; cache_read_input_tokens=7; cache_creation_input_tokens=2} } -Compress))
$out = [Console]::OpenStandardOutput(); $out.Write($bytes, 0, $bytes.Length); $out.Flush()
'@, (New-Object Text.UTF8Encoding($true)))
$shell = (Get-Process -Id $PID).Path
if ($env:OS -eq 'Windows_NT') {
    $claude = Join-Path $dir 'claude.cmd'
    [IO.File]::WriteAllText($claude, "@`"$shell`" -NoProfile -ExecutionPolicy Bypass -File `"%~dp0stub.ps1`"`r`n")
} else {
    $claude = Join-Path $dir 'claude'
    [IO.File]::WriteAllText($claude, "#!/bin/sh`nexec '$shell' -NoProfile -File '$stub'`n"); & chmod +x $claude
}

# --- Two chapters whose local style IDs mean different things ---
function New-Chapter([string]$path, [int]$number, [int]$size, [string]$font) {
    $hp = 'http://www.hancom.co.kr/hwpml/2011/paragraph'; $hh = 'http://www.hancom.co.kr/hwpml/2011/head'
    $y = -2000
    $line = { param($n) $s = ''; for ($i = 0; $i -lt $n; $i++) { $script:y += 2000; if ($script:y -gt 60000) { $script:y = 0 }; $s += "<hp:lineseg textpos=`"$($i * 40)`" vertpos=`"$script:y`" vertsize=`"1000`" spacing=`"1000`"/>" }; "<hp:linesegarray>$s</hp:linesegarray>" }
    $script:y = -2000
    $paras = "<hp:p paraPrIDRef=`"0`" styleIDRef=`"0`"><hp:run charPrIDRef=`"1`"><hp:secPr outlineShapeIDRef=`"0`"><hp:pagePr width=`"59528`" height=`"84186`"><hp:margin header=`"4252`" footer=`"4252`" left=`"8504`" right=`"8504`" top=`"5668`" bottom=`"4252`"/></hp:pagePr></hp:secPr><hp:t>제${number}장 시험</hp:t></hp:run>$(& $line 1)</hp:p>"
    for ($i = 1; $i -le 60; $i++) {
        $paras += "<hp:p paraPrIDRef=`"0`" styleIDRef=`"0`"><hp:run charPrIDRef=`"1`"><hp:t>$number.$i 항목</hp:t></hp:run>$(& $line 1)</hp:p>"
        $paras += "<hp:p paraPrIDRef=`"1`" styleIDRef=`"0`"><hp:run charPrIDRef=`"0`"><hp:t>제어 구역의 정격 차압은 $(100 + $i) Pa이며 이 값을 계속 유지해야 한다. 이 설명은 앞의 내용을 그대로 반복한다.</hp:t></hp:run>$(& $line 2)</hp:p>"
    }
    $paras += "<hp:p paraPrIDRef=`"0`" styleIDRef=`"0`"><hp:run charPrIDRef=`"0`"><hp:pic><hp:img binaryItemIDRef=`"image1`"/></hp:pic><hp:t/></hp:run>$(& $line 1)</hp:p>"
    $fonts = (@('HANGUL', 'LATIN', 'HANJA', 'JAPANESE', 'OTHER', 'SYMBOL', 'USER') | ForEach-Object { "<hh:fontface lang=`"$_`" fontCnt=`"1`"><hh:font id=`"0`" face=`"$font`"/></hh:fontface>" }) -join ''
    $ref = 'hangul="0" latin="0" hanja="0" japanese="0" other="0" symbol="0" user="0"'
    $header = "<hh:head xmlns:hh=`"$hh`" secCnt=`"1`"><hh:refList><hh:fontfaces itemCnt=`"7`">$fonts</hh:fontfaces><hh:charProperties itemCnt=`"2`"><hh:charPr id=`"0`" height=`"$size`"><hh:fontRef $ref/></hh:charPr><hh:charPr id=`"1`" height=`"$($size + 400)`"><hh:fontRef $ref/></hh:charPr></hh:charProperties><hh:paraProperties itemCnt=`"2`"><hh:paraPr id=`"0`"/><hh:paraPr id=`"1`" indent=`"$($number * 100)`"/></hh:paraProperties><hh:styles itemCnt=`"1`"><hh:style id=`"0`" name=`"본문`" paraPrIDRef=`"1`" charPrIDRef=`"0`" nextStyleIDRef=`"0`"/></hh:styles></hh:refList></hh:head>"
    $parts = [ordered]@{
        'mimetype' = 'application/hwp+zip'; 'Contents/header.xml' = $header
        'BinData/image1.bmp' = "picture of chapter $number"
        'Contents/section0.xml' = "<hs:sec xmlns:hs=`"http://www.hancom.co.kr/hwpml/2011/section`" xmlns:hp=`"$hp`">$paras</hs:sec>"
        'Contents/content.hpf' = '<opf:package xmlns:opf="http://www.idpf.org/2007/opf/"><opf:manifest><opf:item id="header" href="Contents/header.xml"/><opf:item id="image1" href="BinData/image1.bmp"/><opf:item id="section0" href="Contents/section0.xml"/></opf:manifest><opf:spine><opf:itemref idref="header"/><opf:itemref idref="section0"/></opf:spine></opf:package>'
    }
    Add-Type -AssemblyName System.IO.Compression; Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::Open($path, [IO.Compression.ZipArchiveMode]::Create)
    try { foreach ($k in $parts.Keys) { $w = New-Object IO.StreamWriter($zip.CreateEntry($k).Open(), $utf8); try { $w.Write($parts[$k]) } finally { $w.Dispose() } } } finally { $zip.Dispose() }
}
try {
    $files = @(); $sizes = @(1000, 1100); $faces = @('FontA', 'FontB')
    foreach ($n in 1, 2) {
        $path = Join-Path $project "inputs/$n.hwpx"; New-Chapter $path $n $sizes[$n - 1] $faces[$n - 1]
        $files += [pscustomobject]@{ id = "chapter$n"; name = "Chapter $n.hwpx"; path = $path; source = $path; hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash; volume = 1; excluded = $false; reduction = -1 }
    }
    $settings = Default-Settings; $settings.title = 'Test book'; $settings.output = Join-Path $dir 'results'; $settings.targetMode = 'percent'; $settings.reduction = 30
    Assert (!$settings.useHancom) 'Hancom is off by default'
    Save-Json (Project-File $project) ([pscustomobject]@{ id = 'abcdef1234567890'; settings = $settings; files = $files; created = '' })
    function App-Config { [pscustomobject]@{ claudePath = $claude; consent = $true; autoUpdate = $false; lastProject = ''; updateFolder = '' } }

    Run-StructuredWorker $project $false
    $state = Read-Json (State-File $project)
    Write-Host "state: $($state.status) / $($state.detail)"
    if ($state.report) { Write-Host ([IO.File]::ReadAllText($state.report)) }
    Assert ($state.filesDone -eq 2) 'both chapters finished'
    $u=Usage-Summary $state.run;Assert ($u.calls -gt 0 -and $u.calls -eq $u.measured -and $u.inputTokens -eq 123*$u.calls -and $u.cacheRead -eq 7*$u.calls) 'usage recorded with actual supplied fields'
    $before=$u.calls;Run-StructuredWorker $project $false;$state=Read-Json (State-File $project);$u=Usage-Summary $state.run;Assert ($u.calls -eq $before -and $state.reused -gt 0 -and $state.filesDone -eq 2) 'completed chapters resumed with no additional Claude calls'
    foreach ($r in @($state.fileResults)) { Assert ($r.pages -gt 0 -and $r.outPages -gt 0 -and $r.outPages -lt $r.pages) "$($r.name): $($r.pages) pages -> about $($r.outPages)" }
    $out = @(Get-ChildItem -LiteralPath $settings.output -Recurse -Filter '*.hwpx' -File)
    Assert ($out.Count -eq 3) 'two chapters and one merged volume were saved'
    $book = Hx-Scan (@($out | Where-Object { $_.Name -like '*최종통합본*' })[0].FullName)
    Assert ($book.paragraphs -eq 244 -and $book.objects.pic -eq 2) 'the merged volume holds every paragraph and picture'
    Assert (!$book.text.Contains('그대로 반복한다') -and $book.text.Contains('160 Pa')) 'the merged volume holds the edited text'
    foreach ($f in $files) { Assert ((Get-FileHash -LiteralPath $f.path -Algorithm SHA256).Hash -eq $f.hash) "$($f.name) is unchanged" }

    # The verifier must notice when a chapter's formatting is altered by a merge.
    $chapters = @($out | Where-Object { $_.Name -notlike '*최종통합본*' } | Sort-Object Name | ForEach-Object { $_.FullName })
    $caught = $false; try { Hx-RequireMergedFormat @($chapters[1], $chapters[0]) (@($out | Where-Object { $_.Name -like '*최종통합본*' })[0].FullName) } catch { $caught = $true }
    Assert $caught 'a wrong merge is rejected'
    # An actual legacy-format project key, chunk file and batch layout seeded before first v1.3.0 start.
    $legacyProject=Join-Path $dir 'legacy_project';[IO.Directory]::CreateDirectory($legacyProject)|Out-Null
    $legacySettings=Default-Settings;$legacySettings.title='Legacy interrupted';$legacySettings.output=Join-Path $dir 'legacy_results';$legacySettings.targetMode='percent';$legacySettings.reduction=30
    $legacyDoc=[pscustomobject]@{id='legacy1234567890';settings=$legacySettings;files=$files;created=''}
    Save-Json (Project-File $legacyProject) $legacyDoc
    $legacyRead=Read-Json (Project-File $legacyProject)
    $legacyKey=(Hash-Text ('hx-v1.2.2|'+(ConvertTo-Json -InputObject $legacyRead -Depth 30 -Compress))).Substring(0,20)
    $legacyRun=Join-Path (Join-Path $legacyProject 'runs') $legacyKey
    $legacyDir=Join-Path $legacyRun $files[0].id;[IO.Directory]::CreateDirectory($legacyDir)|Out-Null
    $legacyScan=Hx-Scan $files[0].path;$legacyBatches=@(Hx-Batches $legacyScan.rows $legacySettings.chunkSize);$first=@($legacyBatches[0].rows)
    $resumeItems=@($first|ForEach-Object {[pscustomobject]@{id=$_.id;text=$_.text.Replace(' 이 설명은 앞의 내용을 그대로 반복한다.','')}})
    Save-Json (Join-Path $legacyDir 'chunks.json') @('legacy')
    $legacyCP=Join-Path $legacyDir 'chunk_0000.json'
    Save-Json $legacyCP ([pscustomobject]@{items=$resumeItems;fallback=$false;issues=@();chars=100})
    $legacyHash=(Get-FileHash -LiteralPath $legacyCP -Algorithm SHA256).Hash
    Run-StructuredWorker $legacyProject $false
    $legacyState=Read-Json (State-File $legacyProject)
    Assert ($legacyState.run -eq $legacyRun -and $legacyState.filesDone -eq 2 -and $legacyState.reused -ge 1 -and (Get-FileHash -LiteralPath $legacyCP -Algorithm SHA256).Hash -eq $legacyHash) 'v1.2.6 interrupted project reuses exact original checkpoint'

} finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
Write-Host 'All tests passed'
exit 0
