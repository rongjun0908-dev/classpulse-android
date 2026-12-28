@echo off
setlocal
pushd "%~dp0"
where flutter >nul 2>&1
if errorlevel 1 (
  echo [ERROR] Flutter SDK is not in PATH. Install Flutter 3.x + Android SDK first.
  exit /b 1
)
call flutter pub get
if errorlevel 1 exit /b 1
echo Building lean Release APK (arm64-v8a / armeabi-v7a split)...
call flutter build apk --release --split-per-abi
if errorlevel 1 exit /b 1
echo.
echo [SUCCESS] Lean Release APKs ready at:
echo   %CD%\build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
popd
exit /b 0
