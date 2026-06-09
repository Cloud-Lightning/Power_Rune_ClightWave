@echo off
setlocal

set "FLUTTER_ROOT=D:\DevTools\flutter"
set "ANDROID_SDK_ROOT=D:\Android\sdk"
set "ANDROID_HOME=D:\Android\sdk"
set "JAVA_HOME=D:\DevTools\jdk-17.0.19.10-hotspot"
set "PATH=%JAVA_HOME%\bin;%ANDROID_SDK_ROOT%\cmdline-tools\latest\bin;%ANDROID_SDK_ROOT%\platform-tools;%FLUTTER_ROOT%\bin;%PATH%"

echo Using Flutter: %FLUTTER_ROOT%
echo Using Android SDK: %ANDROID_SDK_ROOT%
echo Using Java: %JAVA_HOME%

call flutter doctor -v
if errorlevel 1 exit /b 1

call flutter pub get
if errorlevel 1 exit /b 1

call flutter build apk --release
if errorlevel 1 exit /b 1

echo.
echo APK:
echo %~dp0build\app\outputs\flutter-apk\app-release.apk

endlocal
