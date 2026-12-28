# Tries tools\keep.bat of a round on real Windows: keep.ps1 <path of keep.bat>
$ErrorActionPreference = "Stop"
$bat = (Resolve-Path $args[0]).Path
$script:bad = 0
$root = Join-Path $env:TEMP "keep test $(Get-Random)"      # with spaces on purpose
$old = [DateTime]"2026-12-01T10:00:00"; $new = [DateTime]"2026-12-02T10:00:00"

function Put($dir, $name, $text, $time) {
    New-Item -ItemType Directory -Force $dir | Out-Null
    $f = Join-Path $dir $name
    [IO.File]::WriteAllText($f, $text); (Get-Item $f).LastWriteTime = $time
}
function Text($dir, $name) {
    $f = Join-Path $dir $name
    if (Test-Path $f) { [IO.File]::ReadAllText($f) } else { "(missing)" }
}
function Is($what, $got, $want) {
    if ($got -ceq $want) { "ok    $what" } else { "WRONG $what : got '$got', wanted '$want'"; $script:bad++ }
}
function Start-Case($name) {
    $script:game = Join-Path $root "$name\QDC"; $script:data = "$game\qdc\data"; $script:kept = Join-Path $root "$name-appdata\QDC"
    New-Item -ItemType Directory -Force "$game\tools", $data | Out-Null
    Copy-Item $bat "$game\tools\keep.bat"
    $env:APPDATA = Join-Path $root "$name-appdata"; New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
}
function Run-Keep { Push-Location $game; cmd /c "call tools\keep.bat" | Out-Null; Pop-Location }

Start-Case "deleted"
Put $data "qdc_settings.txt" "s" $new
Put $kept "qdc_hero2.txt" "a hero that was deleted" $old
Put $data "qdc_hero2.txt" "" $new
Put $data "qdc_hero1.txt" "played on" $new
Put $kept "qdc_hero1.txt" "before" $old
Run-Keep
Is "a deleted hero stays deleted in the game" (Text $data "qdc_hero2.txt") ""
Is "a deleted hero is emptied in APPDATA too" (Text $kept "qdc_hero2.txt") ""
Is "a hero that was played is kept" (Text $kept "qdc_hero1.txt") "played on"
Run-Keep
Is "and it stays so the next time" ((Text $data "qdc_hero2.txt") + (Text $kept "qdc_hero2.txt")) ""

Start-Case "newfolder"
$names = "settings", "save", "save_old", "nemesis", "hero1", "hero1_backup", "hero1_backup2", "hero1_damaged", "hero_deleted1", "old_heroes", "left", "last_hero"
foreach ($n in $names) { Put $kept "qdc_$n.txt" "my $n" $old }
Put $kept "qdc_hero2.txt" "" $old
Run-Keep
foreach ($n in $names) { Is "a new folder gets $n" (Text $data "qdc_$n.txt") "my $n" }
Is "a new folder does not get a deleted hero" (Text $data "qdc_hero2.txt") ""

Start-Case "newer"
Put $data "qdc_settings.txt" "s" $old
Put $data "qdc_hero1.txt" "level 5" $old
Put $kept "qdc_hero1.txt" "level 9" $new
Run-Keep
Is "the newer hero wins the other way round too" (Text $data "qdc_hero1.txt") "level 9"

# keep.bat looks two folders up, so this one mustn't have the folders above as neighbours.
$root = Join-Path $root "alone\alone"
Start-Case "firsttime"
$other = Join-Path $root "firsttime\QDC-round41\QDC\qdc\data"
foreach ($n in "settings", "hero1", "old_heroes") { Put $other "qdc_$n.txt" "old $n" $old }
Run-Keep
foreach ($n in "settings", "hero1", "old_heroes") { Is "an older folder next door gives $n" (Text $data "qdc_$n.txt") "old $n" }

if ($bad) { "$bad WRONG"; exit 1 }
"ALL GOOD"
