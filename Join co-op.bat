@echo off
rem Joins a friend's QDC game. See README.md, "Co-op".
cd /d "%~dp0"
call tools\find_fte.bat || goto :eof
set /p ADDR=Host's address (for example 203.0.113.5:27500): 
start "" "%FTE%" +connect %ADDR%
