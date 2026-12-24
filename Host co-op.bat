@echo off
rem Starts QDC as a host that up to 3 friends can join. See README.md, "Co-op".
cd /d "%~dp0"
call tools\find_fte.bat || goto :eof
call tools\keep.bat
set /a CODE=%RANDOM% %% 9000 + 1000
set ROOM=qdc%RANDOM%%CODE%
echo.
echo   Room name:  %ROOM%
echo.
echo Send that to your friends (it is already copied, so just paste it).
echo They run "Join co-op.bat" and type it. No router changes are needed.
echo.
echo If the room name doesn't work, friends can type your address instead,
echo for example 203.0.113.5:27500. That way needs UDP port 27500 forwarded.
echo.
echo If Windows asks about the firewall, tick both boxes and choose Allow.
echo Your game has to stay open while friends play. This window closes by itself
echo when you stop: it keeps a copy of your settings and saved game.
<nul set /p "=%ROOM%" | clip
start "" /wait "%FTE%" +maxplayers 4 +sv_public /%ROOM% +map qdc_village
call tools\keep.bat
