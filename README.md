# Clight Gateway Mobile App

This is the Flutter mobile app source for the ESP32-C3 Clight gateway.

Current app features:

- WiFi HTTP: POST `http://192.168.4.1/api/command`
- BLE NUS: scan and connect to `Clight-C3`
- `0..63` command button grid
- `64` invalid command test button
- recent send log and response display

Current dependency versions:

- `flutter_blue_plus 1.36.8`
- `http 1.6.0`
- `permission_handler 12.0.3`

## Toolchain

The Android build toolchain has been installed and verified on this machine:

- Flutter: `D:\DevTools\flutter`
- Android SDK: `D:\Android\sdk`
- JDK: `D:\DevTools\jdk-17.0.19.10-hotspot`

Current APK output:

```text
C:\Users\12715\Desktop\esp32_c3\mobile_app\build\app\outputs\flutter-apk\app-release.apk
```

## Build

Recommended:

```bat
cd /d C:\Users\12715\Desktop\esp32_c3\mobile_app
build_apk.bat
```

Manual build:

```bat
set FLUTTER_ROOT=D:\DevTools\flutter
set ANDROID_SDK_ROOT=D:\Android\sdk
set ANDROID_HOME=D:\Android\sdk
set JAVA_HOME=D:\DevTools\jdk-17.0.19.10-hotspot
set PATH=%JAVA_HOME%\bin;%ANDROID_SDK_ROOT%\cmdline-tools\latest\bin;%ANDROID_SDK_ROOT%\platform-tools;%FLUTTER_ROOT%\bin;%PATH%
cd /d C:\Users\12715\Desktop\esp32_c3\mobile_app
flutter pub get
flutter build apk --release
```

APK path:

```text
C:\Users\12715\Desktop\esp32_c3\mobile_app\build\app\outputs\flutter-apk\app-release.apk
```

## Platform Notes

Android is buildable and already produces an APK.

iOS uses the same Flutter business logic source, but IPA generation still requires a Mac, Xcode, and Apple signing.

If Flutter is upgraded later and the platform shell needs to be refreshed:

```bat
cd /d C:\Users\12715\Desktop\esp32_c3\mobile_app
flutter create --platforms=android,ios --org com.clight .
```

After refresh, keep these settings:

- Android package and `applicationId`: `com.clight.gateway`
- BLE permissions, `INTERNET`, and `android:usesCleartextTraffic="true"` in `AndroidManifest.xml`
- `flutter_blue_plus` keep rule in `android/app/proguard-rules.pro`
- Bluetooth and local network usage descriptions in `ios/Runner/Info.plist`

## Usage

HTTP mode:

1. Connect the phone to the ESP32-C3 hotspot: `Clight-C3` / `clight1234`
2. Open the app and select `WiFi HTTP`
3. Keep the default HTTP endpoint: `http://192.168.4.1/api/command`
4. Tap `17`
5. Expected result: the app shows success, ESP32-C3 UART IO0 outputs byte `0x11`, and WS2812B flashes green

BLE mode:

1. Open the app and select `BLE NUS`
2. Tap scan and connect to `Clight-C3`
3. Tap `17`
4. Expected result: the app receives `OK 17`, and ESP32-C3 UART IO0 outputs byte `0x11`

Invalid test:

- Tap `Test 64`
- Expected result: the app shows failure, ESP32-C3 UART does not transmit, and WS2812B flashes red

## BLE UUIDs

```text
NUS Service: 6e400001-b5a3-f393-e0a9-e50e24dcca9e
NUS RX:      6e400002-b5a3-f393-e0a9-e50e24dcca9e
NUS TX:      6e400003-b5a3-f393-e0a9-e50e24dcca9e
```

The app writes text digits such as `17` to RX and listens on TX notifications for `OK 17\n` or `ERR invalid-command\n`.
