@echo off
rem Starts QDC as a host that up to 3 friends can join. See README.md, "Co-op".
cd /d "%~dp0"
call tools\find_fte.bat || goto :eof
echo Hosting on UDP port 27500.
echo Friends run "Join co-op.bat" and type your address, for example 203.0.113.5:27500
start "" "%FTE%" +sv_public 0 +maxplayers 4 +map qdc_village
pause
