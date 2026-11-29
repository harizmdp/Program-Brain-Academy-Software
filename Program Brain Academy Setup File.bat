@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Program Brain Academy - STM32 Toolchain Setup

:: ------------------------------------------------------------
:: Request Administrator permission FIRST
:: ------------------------------------------------------------
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
      "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

:: ------------------------------------------------------------
:: Welcome Screen
:: ------------------------------------------------------------
color 0B
cls

echo.
echo  ================================================================================
echo.
echo   PPPPP    RRRRR     OOOOO    GGGGGG   RRRRR     AAAAA    M     M
echo   P    P   R    R   O     O   G        R    R   A     A   MM   MM
echo   PPPPP    RRRRR    O     O   G  GGG   RRRRR    AAAAAAA   M M M M
echo   P        R   R    O     O   G    G   R   R    A     A   M  M  M
echo   P        R    R    OOOOO     GGGG    R    R   A     A   M     M
echo.
echo   BBBBB    RRRRR      AAAAA    IIIII   N     N
echo   B    B   R    R    A     A     I     NN    N
echo   BBBBB    RRRRR     AAAAAAA     I     N N   N
echo   B    B   R   R     A     A     I     N  N  N
echo   BBBBB    R    R    A     A   IIIII   N   N N
echo.
echo       AAAAA    CCCCC    AAAAA    DDDD     EEEEE   M     M   Y     Y
echo      A     A   C       A     A   D   D    E       MM   MM    Y   Y
echo      AAAAAAA   C       AAAAAAA   D    D   EEEE    M M M M     Y Y
echo      A     A   C       A     A   D   D    E       M  M  M      Y
echo      A     A    CCCCC  A     A   DDDD     EEEEE   M     M      Y
echo.
echo                    Welcome to Program Brain Academy
echo.
echo  ================================================================================
echo.
echo                  STM32 Toolchain Auto Installer
echo               MSYS2 + Make + GCC + ARM GCC + PATH
echo.
echo  ================================================================================

echo.
echo                  Press any key to start installation...
echo.
pause >nul

cls
echo ============================================================
echo   Program Brain Academy - STM32 Toolchain Auto Installer
echo ============================================================
echo.
echo Administrator permission confirmed.
echo Starting installation...
echo.

set "MSYS2_ROOT=C:\msys64"
set "MSYS2_BASH=%MSYS2_ROOT%\usr\bin\bash.exe"
set "INSTALLER=%TEMP%\msys2-base-x86_64-latest.sfx.exe"
set "MSYS2_URL=https://github.com/msys2/msys2-installer/releases/download/nightly-x86_64/msys2-base-x86_64-latest.sfx.exe"

echo [1/8] Checking MSYS2...

if exist "%MSYS2_BASH%" (
    echo MSYS2 is already installed at %MSYS2_ROOT%.
) else (
    echo MSYS2 is not installed.
    echo Downloading the official MSYS2 x86_64 self-extracting package...
    echo.

    if exist "%INSTALLER%" del /f /q "%INSTALLER%"

    curl.exe -fL ^
    --retry 5 ^
    --retry-all-errors ^
    --retry-delay 5 ^
    --connect-timeout 30 ^
    "%MSYS2_URL%" ^
    -o "%INSTALLER%"

    set "CURL_RESULT=!errorlevel!"

    if not "!CURL_RESULT!"=="0" (
        echo.
        echo ERROR: MSYS2 download failed.
        echo CURL exit code: !CURL_RESULT!
        if exist "%INSTALLER%" del /f /q "%INSTALLER%"
        goto :FAILED
    )

    if not exist "%INSTALLER%" (
        echo.
        echo ERROR: Installer file was not downloaded.
        goto :FAILED
    )

    for %%A in ("%INSTALLER%") do set "FILESIZE=%%~zA"

    echo.
    echo Download completed successfully.
    echo Installer size: !FILESIZE! bytes

    if !FILESIZE! LSS 30000000 (
        echo.
        echo ERROR: Downloaded MSYS2 package appears incomplete.
        del /f /q "%INSTALLER%"
        goto :FAILED
    )

    echo.
    echo Extracting MSYS2 to C:\msys64 ...
    echo Please do not close this window.
    echo.

    start "" /wait "%INSTALLER%" -y -oC:\

    set "INSTALL_RESULT=!errorlevel!"

    echo.
    echo Extractor exit code: !INSTALL_RESULT!

    if not "!INSTALL_RESULT!"=="0" (
        echo.
        echo ERROR: MSYS2 extraction returned an error.
        goto :FAILED
    )

    if not exist "%MSYS2_BASH%" (
        echo.
        echo ERROR: MSYS2 installation folder was not created.
        goto :FAILED
    )

    echo.
    echo MSYS2 extracted successfully.
)

echo.
echo [2/8] Initializing MSYS2 first-run environment...
set "CHERE_INVOKING=yes"
set "MSYSTEM=UCRT64"

"%MSYS2_BASH%" -lc " "
if errorlevel 1 goto :FAILED

echo.
echo [3/8] Checking MSYS2 package signing keyring...

"%MSYS2_BASH%" -lc "if [ ! -f /etc/pacman.d/gnupg/pubring.kbx ]; then pacman-key --init && pacman-key --populate msys2; else pacman-key --populate msys2; fi"

if errorlevel 1 (
    echo.
    echo ERROR: MSYS2 keyring initialization failed.
    goto :FAILED
)

echo.
echo Keyring is ready.

echo.
echo [4/8] Updating MSYS2 packages...
echo Automatic confirmation is enabled. No manual Y input is required.
echo Slow-download timeout is disabled.
echo.

call :PACMAN_UPDATE
if errorlevel 1 goto :FAILED

echo.
echo Running the second MSYS2 update pass...
call :PACMAN_UPDATE
if errorlevel 1 goto :FAILED

echo.
echo [5/8] Installing GNU Make...
call :PACMAN_INSTALL "make"
if errorlevel 1 goto :FAILED

echo.
echo [6/8] Installing UCRT64 GCC...
call :PACMAN_INSTALL "mingw-w64-ucrt-x86_64-gcc"
if errorlevel 1 goto :FAILED

echo.
echo [7/8] Installing ARM GCC for STM32...
call :PACMAN_INSTALL "mingw-w64-ucrt-x86_64-arm-none-eabi-gcc"
if errorlevel 1 goto :FAILED

echo.
echo [8/8] Adding MSYS2 folders to Windows System PATH...

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$p=[Environment]::GetEnvironmentVariable('Path','Machine');" ^
  "$items=@('C:\msys64\ucrt64\bin','C:\msys64\usr\bin');" ^
  "foreach($i in $items){" ^
  "  if(($p -split ';') -notcontains $i){" ^
  "    $p=$p.TrimEnd(';')+';'+$i" ^
  "  }" ^
  "};" ^
  "[Environment]::SetEnvironmentVariable('Path',$p,'Machine')"

if errorlevel 1 goto :FAILED

set "PATH=C:\msys64\ucrt64\bin;C:\msys64\usr\bin;%PATH%"

echo.
echo ============================================================
echo   VERIFYING INSTALLATION
echo ============================================================
echo.

echo ----- GNU Make -----
make --version
if errorlevel 1 goto :FAILED

echo.
echo ----- UCRT64 GCC -----
gcc --version
if errorlevel 1 goto :FAILED

echo.
echo ----- ARM GCC -----
arm-none-eabi-gcc --version
if errorlevel 1 goto :FAILED

echo.
echo ============================================================
echo   INSTALLATION COMPLETED SUCCESSFULLY
echo ============================================================
echo.
echo MSYS2     : C:\msys64
echo Make      : Installed
echo UCRT64 GCC: Installed
echo ARM GCC   : Installed
echo PATH      : Updated
echo.
echo Please close and reopen VS Code / Command Prompt before use.
echo.
pause
exit /b 0


:: ============================================================
:: MSYS2 UPDATE WITH RETRY
:: ============================================================
:PACMAN_UPDATE
set "TRY=1"

:UPDATE_RETRY
echo Update attempt !TRY! of 3...

"%MSYS2_BASH%" -lc "pacman --noconfirm --disable-download-timeout -Syuu"
set "RC=!errorlevel!"

if "!RC!"=="0" (
    echo MSYS2 update completed successfully.
    exit /b 0
)

if !TRY! GEQ 3 (
    echo.
    echo ERROR: MSYS2 update failed after 3 attempts.
    exit /b 1
)

echo.
echo Update failed with exit code !RC!. Retrying in 5 seconds...
timeout /t 5 /nobreak >nul
set /a TRY+=1
goto :UPDATE_RETRY


:: ============================================================
:: PACKAGE INSTALL WITH RETRY
:: ============================================================
:PACMAN_INSTALL
set "PACKAGE=%~1"
set "TRY=1"

:INSTALL_RETRY
echo Installing %PACKAGE% - attempt !TRY! of 3...

"%MSYS2_BASH%" -lc "pacman --noconfirm --disable-download-timeout -S --needed %PACKAGE%"
set "RC=!errorlevel!"

if "!RC!"=="0" (
    echo %PACKAGE% installed successfully.
    exit /b 0
)

if !TRY! GEQ 3 (
    echo.
    echo ERROR: Failed to install %PACKAGE% after 3 attempts.
    exit /b 1
)

echo.
echo Package install failed with exit code !RC!. Retrying in 5 seconds...
timeout /t 5 /nobreak >nul
set /a TRY+=1
goto :INSTALL_RETRY


:FAILED
echo.
echo ============================================================
echo   INSTALLATION FAILED
echo ============================================================
echo.
echo Please take a screenshot of this window and share it for support.
echo.
pause
exit /b 1
