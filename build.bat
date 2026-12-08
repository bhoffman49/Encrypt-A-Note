@echo off
rem Build Encrypt-A-Note.  Delphi 12 (RAD Studio 23.0) command-line build,
rem no .dproj: dcc32 + brcc32, same as Folder Clone.
rem
rem   build.bat                  debug build (symbols in, optimisation off)
rem   build.bat release          release build (-$D- -$L- -$O+), everything
rem                              rebuilt with the same flags so the tests
rem                              exercise the code the EXE ships
rem   build.bat install          also copy the EXE to a normal folder outside
rem                              this workspace (see the note at the end)
rem   build.bat release install   both
rem
rem Run with "install" FROM EXPLORER, not from the agent shell: the workspace
rem carries a Low integrity label, and a copy written by a Low process inherits
rem it.  A copy written by your desktop session does not, and needs no launcher.
setlocal EnableDelayedExpansion
set BDSBIN=C:\Program Files (x86)\Embarcadero\Studio\23.0\bin
set RELFLAGS=
set INSTALL=0
for %%A in (%*) do (
  if /i "%%A"=="release" set "RELFLAGS=-$D- -$L- -$O+"
  if /i "%%A"=="install" set INSTALL=1
)
cd /d "%~dp0"

if defined RELFLAGS (echo Build type: release) else (echo Build type: debug)

echo [1/6] Source encoding check
powershell -NoProfile -ExecutionPolicy Bypass -File "tools\check_encoding.ps1"
if errorlevel 1 (
  echo BUILD FAILED: a source file has non-ASCII bytes without a UTF-8 BOM.
  echo              dcc32 would read it as Windows-1252 and produce mojibake.
  exit /b 1
)

echo [2/6] Resource script
pushd src
"%BDSBIN%\brcc32.exe" EncryptANote.rc >nul
if errorlevel 1 (
  popd
  echo BUILD FAILED: brcc32 EncryptANote.rc.
  exit /b 1
)
"%BDSBIN%\brcc32.exe" icons.rc >nul
if errorlevel 1 (
  popd
  echo BUILD FAILED: brcc32 icons.rc.
  exit /b 1
)
popd

echo [3/6] Encrypt-A-Note
"%BDSBIN%\dcc32.exe" -B -Q %RELFLAGS% "src\EncryptANote.dpr"
if errorlevel 1 (
  echo BUILD FAILED: dcc32.
  exit /b 1
)

echo [4/6] Engine tools
"%BDSBIN%\dcc32.exe" -B -Q %RELFLAGS% -U"src" "tools\EanTest.dpr"
if errorlevel 1 (
  echo BUILD FAILED: engine tests did not compile.
  exit /b 1
)
"%BDSBIN%\dcc32.exe" -B -Q %RELFLAGS% -U"src" "tools\EanOpen.dpr"
if errorlevel 1 (
  echo BUILD FAILED: EanOpen did not compile.
  exit /b 1
)

echo [5/6] UI state tests
"%BDSBIN%\dcc32.exe" -B -Q %RELFLAGS% -U"src" "tools\UiSmoke.dpr"
if errorlevel 1 (
  echo BUILD FAILED: UI tests did not compile.
  exit /b 1
)

echo [6/6] UI render tool
"%BDSBIN%\dcc32.exe" -B -Q %RELFLAGS% -U"src" "tools\UiShot.dpr"
if errorlevel 1 (
  echo BUILD FAILED: UiShot did not compile.
  exit /b 1
)

if "%INSTALL%"=="1" (
  set "TARGET=%USERPROFILE%\Documents\EncryptANote"
  if not exist "!TARGET!" mkdir "!TARGET!"
  copy /y "src\EncryptANote.exe" "!TARGET!\EncryptANote.exe" >nul
  if errorlevel 1 (
    echo.
    echo INSTALL FAILED: could not copy to !TARGET!
    exit /b 1
  )
  echo.
  echo Installed to !TARGET!\EncryptANote.exe
  echo   That copy was written by this session, so it carries no Low integrity
  echo   label and starts with a plain double-click - no launcher needed.
)

echo.
echo Build OK.
echo   src\EncryptANote.exe    the program
echo   tools\EanTest.exe       engine + envelope checks
echo   tools\EanOpen.exe       open a note from the command line
echo   tools\UiSmoke.exe       main-form state checks
echo   tools\UiShot.exe        renders the forms to PNG
if defined RELFLAGS echo   (release build: no debug info, optimised)
exit /b 0
