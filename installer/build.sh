#!/bin/sh
# Builds "QDC Installer.exe" on Linux, for trying things out. The one that players get is
# built on Windows from QdcInstaller.csproj (.github/workflows/installer.yml). Needs mono-devel and binutils-mingw-w64-x86-64.
# build.sh [output folder] [extra mcs flags]; the default folder is installer/out.
set -e
here=$(cd "$(dirname "$0")" && pwd)
out=${1:-$here/out}
[ $# -gt 0 ] && shift
mkdir -p "$out"
(cd "$here/src" && x86_64-w64-mingw32-windres --preprocessor=cpp --preprocessor-arg=-P --preprocessor-arg=-I. \
  --preprocessor-arg=-I/usr/x86_64-w64-mingw32/include -O res app.rc "$out/app.res")
res=""
for f in "$here"/art/*; do res="$res -resource:$f,$(basename "$f")"; done
# shellcheck disable=SC2086
mcs -target:winexe -optimize+ -define:MONO -sdk:4.7.2-api "$@" -out:"$out/QDC Installer.exe" -win32res:"$out/app.res" $res \
  -resource:"$here/qdc.ico",qdc.ico \
  -resource:"$here/../tools/fonts/BarlowSemiCondensed-SemiBold.ttf",font.ttf \
  -resource:"$here/credits.txt",credits.txt -resource:"$here/../LICENSE",LICENSE \
  -resource:"$here/../maps/LICENSE-LibreQuake-textures.txt",librequake.txt \
  -resource:"$here/../tools/fonts/OFL.txt",ofl.txt \
  -r:System.Windows.Forms.dll -r:System.Drawing.dll -r:System.Web.Extensions.dll \
  -r:System.IO.Compression.dll -r:System.IO.Compression.FileSystem.dll "$here"/src/*.cs
rm "$out/app.res"
