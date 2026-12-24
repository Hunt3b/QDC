@echo off
rem Joins a friend's QDC game. See README.md, "Co-op".
cd /d "%~dp0"
call tools\find_fte.bat || goto :eof
call tools\keep.bat
set ADDR=
set /p "ADDR=Room name (like qdc123454321) or address (like 203.0.113.5:27500): "
if not defined ADDR goto :eof
set "ADDR=%ADDR: =%"
rem An address has a dot or a colon in it. Anything else is a room name.
set "PLAIN=%ADDR:.=%"
set "PLAIN=%PLAIN::=%"
if "%PLAIN%"=="%ADDR%" if not "%ADDR:~0,1%"=="/" set "ADDR=/%ADDR%"
start "" /wait "%FTE%" +connect %ADDR%
call tools\keep.bat
