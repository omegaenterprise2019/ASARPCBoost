@echo off
setlocal
title ASARPCBoost v6.0 PRO - Pure Native C# Builder
cd /d "%~dp0"

echo ============================================================================
echo  ASARPCBoost v6.0 PRO - Building 100%% Pure Native C# EXE
echo  Zero PowerShell - 100%% Clean English UI
echo ============================================================================
echo.

if not exist "ASARPCBoost.cs" goto NO_SOURCE

set "CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
set "WPF=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\WPF"
if exist "%CSC%" goto FOUND_CSC

set "CSC=%WINDIR%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
set "WPF=%WINDIR%\Microsoft.NET\Framework\v4.0.30319\WPF"
if exist "%CSC%" goto FOUND_CSC

echo [ERROR] .NET Framework 4.0 C# compiler csc.exe was not found on this PC.
echo Please install .NET Framework 4.8 Runtime from Microsoft and try again.
echo.
pause
exit /b 1

:NO_SOURCE
echo [ERROR] ASARPCBoost.cs not found in the current folder!
echo Please RIGHT-CLICK the ZIP file and click "Extract All..." first,
echo then run Build_ASARPCBoost.bat from the extracted folder.
echo.
pause
exit /b 1

:FOUND_CSC
echo Compiler found: %CSC%
echo Compiling ASARPCBoost.exe ...
echo.

"%CSC%" /nologo /target:winexe /optimize+ /platform:anycpu ^
    /out:ASARPCBoost.exe ^
    /win32icon:ASAR.ico ^
    /win32manifest:app.manifest ^
    /resource:ASAR.ico,ASAR.ico ^
    /resource:MainWindow.xaml,MainWindow.xaml ^
    /resource:ModalDialog.xaml,ModalDialog.xaml ^
    /r:"%WPF%\PresentationFramework.dll" ^
    /r:"%WPF%\PresentationCore.dll" ^
    /r:"%WPF%\WindowsBase.dll" ^
    /r:System.Xaml.dll ^
    /r:System.Management.dll ^
    /r:System.Web.Extensions.dll ^
    /r:System.Xml.dll ^
    /r:System.Core.dll ^
    /r:System.dll ^
    ASARPCBoost.cs

if errorlevel 1 goto BUILD_FAIL
if not exist "ASARPCBoost.exe" goto BUILD_FAIL

echo ============================================================================
echo  [SUCCESS] ASARPCBoost.exe compiled cleanly!
echo  Location: %~dp0ASARPCBoost.exe
echo  Engine  : 100%% Pure Native C# - Zero PowerShell - 100%% English UI
echo ============================================================================
echo.
pause
exit /b 0

:BUILD_FAIL
echo.
echo [FAILED] Compilation returned errors. See the exact message above.
echo.
pause
exit /b 1
