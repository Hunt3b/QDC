#!/bin/bash
# Rebuild the test map on Linux/macOS (needs ericw-tools on your PATH).
set -e
cd "$(dirname "$0")/.."
python3 tools/make_arena.py maps/qdc_arena.map
cd maps
qbsp qdc_arena.map
vis qdc_arena.bsp
light -extra4 qdc_arena.bsp
cp qdc_arena.bsp qdc_arena.lit ../qdc/maps/
rm -f *.log *.prt *.json
