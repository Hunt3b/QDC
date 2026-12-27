#!/bin/sh
# Tries the installer's insides on two tiny rounds and a pretend GitHub. Needs mono-devel, git and python3.
set -e
here=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d); port=${PORT:-8733}
trap 'kill $server 2>/dev/null; rm -rf "$t"' EXIT
r=$t/repo; mkdir -p "$r/qdc/data/maps"; cd "$r"; git init -q
git config user.name t; git config user.email t@example.com
for n in 1 2; do
  printf '%b\n' "# QDC: Quake Dungeon Crawler (prototype, round $n)\n\n**New in round $n:**\n\n- new things in $n\n\n**From round 0:** old things" > README.md
  echo "code $n" > qdc/progs.dat; echo "map $n" > qdc/data/maps/m.txt
  if [ $n = 1 ]; then echo "@echo off" > "Play QDC.bat"; echo x > qdc/gone.txt; head -c 300000 /dev/urandom > qdc/big.bin
  else rm qdc/gone.txt; echo new > "qdc/a b#1.txt"; echo bad > qdc/data/qdc_save.txt; fi
  git add -A; git commit -qm "$n"; git branch round-$n
done
git branch round-3-try
git archive --format=zip --prefix=QDC/ -o "$t/round-2.zip" round-2
git archive --format=zip -o "$t/other.zip" round-2 README.md
python3 "$here/server.py" "$r" "$port" & server=$!
mcs -sdk:4.7.2-api -nowarn:1702 -out:"$t/tests.exe" -r:System.Web.Extensions.dll -r:System.IO.Compression.dll \
  -r:System.IO.Compression.FileSystem.dll "$here/Tests.cs" "$here/../src/Core.cs"
no_proxy=127.0.0.1 NO_PROXY=127.0.0.1 HOME=$t mono "$t/tests.exe" "$t" "http://127.0.0.1:$port"
