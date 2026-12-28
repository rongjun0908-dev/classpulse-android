@echo off
setlocal
pushd "%~dp0"
where flutter >nul 2>&1
if errorlevel 1 (
  echo Flutter is missing from PATH. Install the Flutter SDK and reopen the terminal.
  goto fail
)
if not exist "assets\home.html" goto missing
if not exist "assets\login.html" goto missing
if not exist "android\app\src\main\AndroidManifest.xml" (
  call flutter create --platforms=android --org org.classpulse --project-name classpulse_demo --empty --no-pub .
  if errorlevel 1 goto fail
  echo.>>android\gradle.properties
  echo kotlin.incremental=false>>android\gradle.properties
)
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; Copy-Item -Path 'branding\*' -Destination 'android\app\src\main\res' -Recurse -Force; $p=(Resolve-Path 'android\app\src\main\AndroidManifest.xml').Path; $xml=[IO.File]::ReadAllText($p).Replace('android:label='+[char]34+'classpulse_demo'+[char]34,'android:label='+[char]34+'@string/classpulse_name'+[char]34).Replace('@mipmap/ic_launcher','@mipmap/ic_classpulse'); [IO.File]::WriteAllText($p,$xml)"
if errorlevel 1 goto fail
call flutter pub get
if errorlevel 1 goto fail
call flutter build apk --debug
if errorlevel 1 goto fail
echo Demo APK: %CD%\build\app\outputs\flutter-apk\app-debug.apk
popd
exit /b 0
:missing
echo Missing HTML assets. Extract the complete ZIP before building.
:fail
echo No new APK confirmed. Check the errors above and run flutter doctor -v.
popd
exit /b 1
