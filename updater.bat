@echo OFF
setlocal enabledelayedexpansion
:: This batch file exists to run updater.ps1 without hassle
pushd "%~dp0"

set "REPO_URL=https://github.com/Forsion07/Best-mpv-ever.git"

:: 1. Check and pull updates from the GitHub repository if Git is available
where git >nul 2>nul
if %errorlevel% equ 0 (
    if exist ".git" (
        echo Checking for updates from GitHub...
        git fetch origin
        git pull --ff-only
        if !errorlevel! neq 0 (
            echo Warning: Could not fast-forward pull updates. Local changes or conflicts may exist.
        )
    ) else (
        echo Initializing repository and pulling latest files...
        git init
        git remote add origin "%REPO_URL%"
        git fetch origin
        git checkout -f main >nul 2>nul || git checkout -f master >nul 2>nul
        git pull origin main >nul 2>nul || git pull origin master >nul 2>nul
    )
) else (
    echo Git was not found in PATH. Skipping repository git pull.
)

:: 2. Check for yt-dlp.exe and deno.exe in the batch file's folder (%~dp0)
if not exist "%~dp0yt-dlp.exe" (
    echo yt-dlp.exe not found. Downloading latest release...
    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
        "Invoke-WebRequest -Uri 'https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe' -OutFile '%~dp0yt-dlp.exe'"
    if not exist "%~dp0yt-dlp.exe" (
        echo Error: Failed to download yt-dlp.exe.
    )
)

if not exist "%~dp0deno.exe" (
    echo deno.exe not found. Downloading latest release...
    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
        "$zip = Join-Path $env:TEMP 'deno-x86_64-pc-windows-msvc.zip'; " ^
        "Invoke-WebRequest -Uri 'https://github.com/denoland/deno/releases/latest/download/deno-x86_64-pc-windows-msvc.zip' -OutFile $zip; " ^
        "Expand-Archive -Path $zip -DestinationPath '%~dp0' -Force; " ^
        "Remove-Item $zip -Force"
    if not exist "%~dp0deno.exe" (
        echo Error: Failed to download deno.exe.
    )
)

:: 3. Run updater.ps1
if exist "%~dp0\installer\updater.ps1" (
    set "updater_script=%~dp0\installer\updater.ps1"
) else (
    set "updater_script=%~dp0\updater.ps1"
)

:: Check if pwsh is in the system's PATH
where pwsh >nul 2>nul
if %errorlevel% equ 0 (
    :: pwsh is in PATH, so run the script using PowerShell 7+
    pwsh -NoProfile -NoLogo -ExecutionPolicy Bypass -File "%updater_script%"
) else (
    :: pwsh is not in PATH, run the script using Windows PowerShell
    powershell -NoProfile -NoLogo -ExecutionPolicy Bypass -File "%updater_script%"
)

:: After update, updater.ps1 should not in same folder as mpv.exe
if exist "%~dp0\installer\updater.ps1" if exist "%~dp0\updater.ps1" (
    del "%~dp0\updater.ps1"
)
timeout 5
endlocal