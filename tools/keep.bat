@echo off
rem Your settings, heroes, saved game and explored maps live in this folder, in qdc\data.
rem A copy is kept in %APPDATA%\QDC, so that a new version of QDC in a new folder
rem goes on where the old one stopped. Whichever is newer wins. Used by the .bat
rem files in the main folder, before the game starts and after it closes.
set "KEEP=%APPDATA%\QDC"
if not defined APPDATA exit /b 0
if not exist "%KEEP%" mkdir "%KEEP%" 2>nul
if not exist "qdc\data" mkdir "qdc\data" 2>nul

rem The very first time: look for an older QDC folder next to this one.
if exist "%KEEP%\qdc_settings.txt" goto :both
if exist "qdc\data\qdc_settings.txt" goto :both
for /d %%d in ("..\*" "..\..\*") do for %%s in ("%%~d" "%%~d\QDC") do call :take "%%~s\qdc\data"

:both
call :copy "%KEEP%" "qdc\data"
call :copy "qdc\data" "%KEEP%"
exit /b 0

:take
if exist "%~1\qdc_settings.txt" call :copy "%~1" "%KEEP%"
exit /b 0

:copy
for %%f in (settings save save_old old_heroes offered save_before42 left last_hero nemesis seen_qdc_village seen_qdc_woods seen_qdc_marrow seen_qdc_far seen_qdc_fell seen_qdc_rime seen_qdc_ash seen_qdc_roost seen_qdc_pans) do if exist "%~1\qdc_%%f.txt" xcopy /D /Y /Q "%~1\qdc_%%f.txt" "%~2" >nul 2>nul
rem The heroes on this computer, and their copies.
if exist "%~1\qdc_hero*.txt" xcopy /D /Y /Q "%~1\qdc_hero*.txt" "%~2" >nul 2>nul
exit /b 0
