#!/bin/bash
# Recompile the QuakeC code on Linux/macOS (needs fteqcc on your PATH).
set -e
cd "$(dirname "$0")/../src/ssqc" && fteqcc progs.src
cd ../csqc && fteqcc -max_globals 262144 -max_strings 8388608 csprogs.src     # takes about a minute
