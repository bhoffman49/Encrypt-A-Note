@echo off
rem Run Encrypt-A-Note from the workspace, at a level Windows will launch.
rem
rem Why this exists: G:\Deepseek carries an inheritable Low integrity label.
rem That label is not damage - it is how the DSH sandbox grants a Low-integrity
rem build process write access to the workspace.  Windows refuses to launch a
rem Low-labelled EXE from Explorer, and every build inherits the label from its
rem folder.
rem
rem The label can be raised by your own account without admin, so this script:
rem   1. raises EncryptANote.exe to Medium,
rem   2. starts it (the running process keeps that level), and
rem   3. puts the label back to Low, so the NEXT build can overwrite the file.
rem
rem If raising the label fails, it falls back to running a copy from an
rem unlabelled folder, which is always launchable.

setlocal
set EXE=%~dp0src\EncryptANote.exe
set FALLBACK=%TEMP%\EncryptANote-run

if not exist "%EXE%" (
  echo.
  echo   src\EncryptANote.exe was not found.  Build it first: build.bat
  echo.
  pause
  exit /b 1
)

icacls "%EXE%" /setintegritylevel Medium >nul 2>&1
if errorlevel 1 goto :fallback

start "" "%EXE%"

rem Give the loader a moment to map the image before touching the file again.
timeout /t 2 /nobreak >nul
icacls "%EXE%" /setintegritylevel Low >nul 2>&1
if errorlevel 1 (
  echo.
  echo   Note: the label could not be reset.  Before the next build, run:
  echo     icacls "%EXE%" /setintegritylevel Low
  echo.
)
exit /b 0

:fallback
if not exist "%FALLBACK%" mkdir "%FALLBACK%" 2>nul
copy /y "%EXE%" "%FALLBACK%\EncryptANote.exe" >nul 2>&1
if errorlevel 1 (
  echo.
  echo   Could not raise the label and could not place a runnable copy.
  echo.
  pause
  exit /b 1
)
echo   Running the copy in %FALLBACK% instead.
start "" "%FALLBACK%\EncryptANote.exe"
exit /b 0
