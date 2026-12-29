# Do packed (.xz inside) maps load in the Windows engine that players get?
$ErrorActionPreference = "Continue"
$w = "C:\w"; New-Item -ItemType Directory -Force $w | Out-Null; Set-Location $w
Invoke-WebRequest "https://fastdl.idtech.space/bin/fteqw-win-x86_64-2026-07-13.zip" -OutFile eng.zip
Invoke-WebRequest "https://github.com/lavenderdotpet/LibreQuake/releases/latest/download/full.zip" -OutFile lq.zip
tar -xf eng.zip; tar -xf lq.zip
$round = (git -C $env:GITHUB_WORKSPACE ls-remote origin "refs/heads/round-*" | ForEach-Object { if ($_ -match 'round-(\d+)$') { [int]$Matches[1] } } | Measure-Object -Maximum).Maximum
Invoke-WebRequest "https://codeload.github.com/$env:GITHUB_REPOSITORY/zip/refs/heads/round-$round" -OutFile q.zip
New-Item -ItemType Directory -Force plain | Out-Null; tar -xf q.zip -C plain --strip-components=1
Copy-Item (Get-ChildItem -Recurse -Filter fteqw*64.exe fteqw-2*) plain
New-Item -ItemType Directory plain\id1 -Force | Out-Null; Copy-Item full\id1\*.pak plain\id1
Copy-Item -Recurse plain packed
python "$env:GITHUB_WORKSPACE\installer\pack_maps.py" packed
"plain  {0:N0}" -f (Get-ChildItem plain\qdc\maps | Measure-Object Length -Sum).Sum
"packed {0:N0}" -f (Get-ChildItem packed\qdc\maps | Measure-Object Length -Sum).Sum
# One run of the game per variant walks through every map. (The dedicated server prints nothing to a file on Windows, so it can't be used.)
# A cut-off map goes last, to prove that a map that won't load is noticed.
$maps = @(Get-ChildItem plain\qdc\maps\*.bsp | ForEach-Object BaseName)
foreach ($v in "plain", "packed") {
  $b = [IO.File]::ReadAllBytes("$w\$v\qdc\maps\qdc_c1.bsp"); [IO.File]::WriteAllBytes("$w\$v\qdc\maps\broken.bsp", $b[0..1000000])
  $t = 5; $c = @()
  foreach ($m in $maps + "broken") { $c += "in $t echo TOUR $m"; $c += "in $t.1 map $m"; $c += "in $($t + 8) screenshot shots/$m.png"; $t += 10 }
  $c += "in $t echo TOUR end"; $c += "in $($t + 1) quit"
  [IO.File]::WriteAllText("$w\$v\qdc\maptour.cfg", ($c -join "`n") + "`n")
}
$ps = foreach ($v in "plain", "packed") {
  Start-Process "$w\$v\fteqw64.exe" -WorkingDirectory "$w\$v" -ArgumentList "-nohome -condebug -window -width 640 -height 400 -nosound +set vid_renderer d3d11 +set sv_public 0 +exec maptour.cfg" -PassThru
}
foreach ($p in $ps) { if (-not $p.WaitForExit(420000)) { $p.Kill(); "HANGS" } }
function Tour($v) {
  $r = @{}; $m = "start"
  foreach ($l in Get-Content (Get-ChildItem -Recurse "$w\$v" -Filter qconsole.log | Select-Object -First 1).FullName) {
    $l = ($l -replace '^\d{4}-\d\d-\d\d \d\d:\d\d:\d\d ?', '').Trim()
    if ($l -match '^TOUR (\S+)') { $m = $Matches[1]; $r[$m] = @() } elseif ($l) { $r[$m] += @($l) }
  }
  $r
}
Add-Type -AssemblyName System.Drawing
function Small($f) {
  if (-not (Test-Path $f)) { return $null }
  $i = [Drawing.Image]::FromFile($f); $s = New-Object Drawing.Bitmap $i, 32, 20; $o = @()
  foreach ($y in 0..19) { foreach ($x in 0..31) { $c = $s.GetPixel($x, $y); $o += $c.R, $c.G, $c.B } }
  $i.Dispose(); , $o
}
$a = Tour plain; $b = Tour packed; $bad = 0
foreach ($m in $maps + "broken") {
  $j = [bool]($b[$m] -match 'joined'); $j0 = [bool]($a[$m] -match 'joined')
  $e = @($b[$m] -match "truncated|couldn't load|corrupt|isn't a lit|not found|decompress|xz")
  $d = @(Compare-Object @($a[$m]) @($b[$m]) | ForEach-Object { $_.SideIndicator + $_.InputObject })
  $p = Small "$w\plain\qdc\shots\$m.png"; $q = Small "$w\packed\qdc\shots\$m.png"; $diff = "no picture"; $avg = ""
  if ($p -and $q) {
    $n = 0; foreach ($k in 0..($p.Count - 1)) { $n += [Math]::Abs($p[$k] - $q[$k]) }; $diff = "{0:N1}" -f ($n / $p.Count)
    $avg = "{0:N0}/{1:N0}" -f ($p | Measure-Object -Average).Average, ($q | Measure-Object -Average).Average
  }
  # The title map has nobody "join", in either copy.
  $ok = ($j -or $m -eq "qdc_title") -and $j -eq $j0 -and -not $e -and [bool]($b[$m] -match 'Changing map')
  if (($m -eq "broken") -eq $ok) { $bad++ }
  "{0,-12} loads plain {1} packed {2}, errors {3}, picture brightness {4} differs by {5} of 255 {6}" -f $m, $j0, $j, $e.Count, $avg, $diff, ($d -join " | ")
}
"--- broken map says:"; $b["broken"] | Select-Object -First 6
"WRONG: $bad"
"DONE"
if ($bad) { exit 1 }
