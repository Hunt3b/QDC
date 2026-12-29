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
$bad = 0
$seen = @{}
foreach ($v in "plain", "packed") {
  foreach ($m in Get-ChildItem plain\qdc\maps\*.bsp) {
    $p = Start-Process "$w\$v\fteqwsv64.exe" -WorkingDirectory "$w\$v" -ArgumentList "-nohome +set sv_public 0 +port 27700 +map $($m.BaseName) +status +quit" -RedirectStandardOutput "$w\$v-$($m.BaseName).txt" -RedirectStandardError "$w\err.txt" -PassThru -NoNewWindow
    if (-not $p.WaitForExit(40000)) { $p.Kill(); "$v $($m.BaseName) hangs" }
    $t = (Get-Content "$w\$v-$($m.BaseName).txt" -Raw) -replace "`r", ""
    if ($v -eq "plain") { $seen[$m.BaseName] = $t; if ($m.BaseName -eq "qdc_e1") { $t } }
    else {
      $x = ($seen[$m.BaseName] -split "`n" | Where-Object { $_ -notmatch 'cpu|uptime|time' }) -join "`n"
      $y = ($t -split "`n" | Where-Object { $_ -notmatch 'cpu|uptime|time' }) -join "`n"
      $up = $t -match "map +: $($m.BaseName)" -or $t -match [regex]::Escape($m.BaseName)
      "{0} same output {1}, map named {2}" -f $m.BaseName, ($x -ceq $y), $up
      if ($x -cne $y) { Compare-Object ($x -split "`n") ($y -split "`n") | Select-Object -First 6 | Format-Table -AutoSize | Out-String }
    }
  }
}
# The client needs a screen; the runner's software Direct3D is enough to load a map and say what it made of it.
foreach ($v in "plain", "packed") {
  $p = Start-Process "$w\$v\fteqw64.exe" -WorkingDirectory "$w\$v" -ArgumentList "-nohome -condebug -window -width 1024 -height 640 -nosound +set vid_renderer d3d11 +set sv_public 0 +map qdc_e1" -PassThru
  Start-Sleep 60
  "client $v still running: $(-not $p.HasExited), memory {0:N0} MB" -f ($p.WorkingSet64 / 1MB)
  Get-ChildItem -Recurse "$w\$v" -Filter "*.log" | ForEach-Object { "--- $($_.Name)"; Get-Content $_.FullName | Select-Object -Last 25 }
  if (-not $p.HasExited) { $p.Kill() }
}
"DONE"
