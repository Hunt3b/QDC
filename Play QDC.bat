@echo off
rem Starts QDC (friends can still join you with "Join co-op.bat").
cd /d "%~dp0"
call tools\find_fte.bat || goto :eof
start "" "%FTE%" +maxplayers 4 +map qdc_village
