@echo off
rem Recompiles the QuakeC code after you edit anything in src\.
rem Needs fteqcc64.exe (from https://www.fteqcc.org) in this folder.
cd /d "%~dp0"
set QCC=
for %%f in (fteqcc64.exe fteqcc.exe) do if not defined QCC if exist "%%f" set QCC=%~dp0%%f
if not defined QCC (
  echo Could not find fteqcc64.exe in this folder. Download it from https://www.fteqcc.org
  pause
  goto :eof
)
echo === Server code (src\ssqc) ===
pushd src\ssqc
"%QCC%" progs.src
if errorlevel 1 goto failed
popd
echo.
echo === Client code (src\csqc) ===
pushd src\csqc
"%QCC%" -max_globals 262144 -max_strings 8388608 csprogs.src
if errorlevel 1 goto failed
popd
echo.
echo === Menu code (src\menu) ===
pushd src\menu
"%QCC%" menu.src
if errorlevel 1 goto failed
popd
echo.
echo Build OK. Start the game again to try your change.
pause
goto :eof

:failed
popd
echo.
echo BUILD FAILED: read the error above. It names the file and line.
pause
