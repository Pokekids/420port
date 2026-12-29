@echo off
setlocal
set "ROOT=%~dp0"
set "RUNTIME=%ROOT%runtime\420port-rx5700-rc3"
set "PROFILE=%ROOT%profiles\rx5700-5600x\native-1080p-profile-b-rc3.env"
set "GAME_EXE=%~1"

if "%GAME_EXE%"=="" if exist "%RUNTIME%\game-dir.txt" (
    set /p GAME_DIR=<"%RUNTIME%\game-dir.txt"
)
if "%GAME_EXE%"=="" if defined GAME_DIR if exist "%GAME_DIR%\game.exe" (
    set "GAME_EXE=%GAME_DIR%\game.exe"
)

if "%GAME_EXE%"=="" (
    echo [420port] Please pass the path to your title executable or write its folder into runtime\420port-rx5700-rc3\game-dir.txt
    echo Example: PLAY_420PORT.cmd "D:\Path\To\Title\game.exe"
    pause
    exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%scripts\start_420port.ps1" -LauncherDir "%RUNTIME%" -GameExe "%GAME_EXE%" -ProfilePath "%PROFILE%" -FrameGen off
exit /b %ERRORLEVEL%
