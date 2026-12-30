#!/bin/bash
# Rebuild the maps on Linux/macOS (needs ericw-tools on your PATH).
#   tools/build_map.sh            all of them
#   tools/build_map.sh qdc_e2     just one
set -e
cd "$(dirname "$0")/.."
python3 tools/make_levels.py "$@"
cd maps
build() {
  m=$1
  qbsp -nopercent -bsp2 $m.map > $m.log
  vis -nopercent $(case $m in qdc_title|qdc_village|qdc_woods|qdc_marrow|qdc_far|qdc_fell|qdc_rime|qdc_ash|qdc_roost|qdc_ask|qdc_pans|qdc_clints|qdc_grike) echo -fast;; esac) $m.bsp >> $m.log
  light -nopercent -extra4 $m.bsp >> $m.log
  grep -iE "warning|leak" $m.log | sort | uniq -c | head -20 || true
  mkdir -p ../qdc/maps
  ! grep -q "Leak file" $m.log || { echo "$m leaks"; return 1; }
  cp $m.bsp $m.lit ../qdc/maps/
}
for m in ${@:-qdc_title qdc_village qdc_woods qdc_marrow qdc_far qdc_fell qdc_rime qdc_ash qdc_roost qdc_ask qdc_pans qdc_clints qdc_grike qdc_tower qdc_e1 qdc_e2 qdc_e3 qdc_e4 qdc_c1 qdc_c2 qdc_c3 qdc_c4 qdc_c5 qdc_c7 qdc_c8 qdc_c10 qdc_c11 qdc_c14 qdc_c16}; do build $m & pids="$pids $!"; done
for p in $pids; do wait $p; done
rm -f *.prt *.json
