@echo off
rem Finds the FTE engine .exe in the QDC folder and puts its name in FTE.
rem Used by the .bat files in the main folder.
set FTE=
for %%f in (fteqw64.exe fteqw.exe fteqw-x86_64.exe fteglqw64.exe fteglqw.exe) do if not defined FTE if exist "%%f" set "FTE=%%f"
if not defined FTE for %%f in (fte*.exe) do call :pick "%%f"
if not defined FTE (
  echo.
  echo Could not find the FTE engine .exe in this folder.
  echo Download the Windows 64-bit zip from https://fteqw.org and put the .exe
  echo from it next to "Play QDC.bat". See README.md, step 2.
  echo.
  pause
  exit /b 1
)
exit /b 0

:pick
if defined FTE exit /b 0
echo %~1 | findstr /i "qcc sv" >nul && exit /b 0
set "FTE=%~1"
exit /b 0
