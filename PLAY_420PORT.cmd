@echo off
setlocal
set "ROOT=%~dp0"
set "RUNTIME="
for %%D in (420port-rx5700-rc4 420port-rx5700-rc3 420port-rx5700-rc2 420port-rx5700-rc1) do (
    if not defined RUNTIME if exist "%ROOT%runtime\%%D\bin\larp.exe" set "RUNTIME=%ROOT%runtime\%%D"
)
if not defined RUNTIME set "RUNTIME=%ROOT%runtime\420port-rx5700-rc4"

set "PROFILE="
for %%P in (native-1080p-profile-b-rc4.env native-1080p-profile-b-rc3.env native-1080p-profile-b-rc2.env) do (
    if not defined PROFILE if exist "%ROOT%profiles\rx5700-5600x\%%P" set "PROFILE=%ROOT%profiles\rx5700-5600x\%%P"
)
if not defined PROFILE set "PROFILE=%ROOT%profiles\rx5700-5600x\native-1080p-profile-b-rc4.env"

set "GAME_EXE=%~1"

if "%GAME_EXE%"=="" if exist "%RUNTIME%\game-dir.txt" (
    set /p GAME_DIR=<"%RUNTIME%\game-dir.txt"
)
if "%GAME_EXE%"=="" if defined GAME_DIR if exist "%GAME_DIR%\game.exe" (
    set "GAME_EXE=%GAME_DIR%\game.exe"
)

if "%GAME_EXE%"=="" (
    echo [420port] Please pass the path to your title executable or write its folder into %RUNTIME%\game-dir.txt
    echo Example: PLAY_420PORT.cmd "D:\Path\To\Title\game.exe"
    pause
    exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%scripts\start_420port.ps1" -LauncherDir "%RUNTIME%" -GameExe "%GAME_EXE%" -ProfilePath "%PROFILE%" -FrameGen off
exit /b %ERRORLEVEL%
