@echo off
rem Starts QDC (friends can still join you with "Join co-op.bat").
cd /d "%~dp0"
call tools\find_fte.bat || goto :eof
call tools\keep.bat
echo.
echo Have fun. This window closes by itself when you stop playing: it keeps a copy
echo of your settings and saved game for the next version of QDC.
start "" /wait "%FTE%" +maxplayers 4 +map qdc_village
call tools\keep.bat
