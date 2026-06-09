# Clight 手机软件使用说明

软件位置：

```text
C:\Users\12715\Desktop\esp32_c3\mobile_app
```

当前 APK：

```text
C:\Users\12715\Desktop\esp32_c3\mobile_app\build\app\outputs\flutter-apk\app-release.apk
```

## 桌面图标

手机桌面图标已经改成使用这张图：

```text
C:\Users\12715\Desktop\esp32_c3\mobile_app\assets\images\clight_logo.png
```

已经同步处理：

- Android 桌面图标
- iOS AppIcon 全尺寸图标
- Android manifest 已明确使用 `@mipmap/ic_launcher`
- 手机桌面显示名统一为 `Clight`

## 软件是做什么的

Clight 用来给 ESP32-C3 Clight 网关发送 `0..63` 的单字节指令。

支持两种发送方式：

- `WiFi HTTP`
- `BLE NUS`

当发送成功后，ESP32-C3 会把对应值通过 UART 发出去，同时 WS2812B 会闪灯。

## 软件界面

现在是常规软件结构，不再是一整页长滚动：

- `控制`
- `记录`
- `设置`

### 1. 控制

控制页负责发指令。

包括：

- 当前连接方式
- HTTP / BLE 切换
- HTTP 地址输入
- BLE 扫描与连接
- 指令区间切换：`0-15`、`16-31`、`32-47`、`48-63`
- 每屏 16 个指令按钮
- `Test 64` 错误测试按钮

### 2. 记录

记录页显示最近发送结果。

每条记录包含：

- 时间
- 通道
- 数值
- 成功 / 失败
- 返回文本

### 3. 设置

设置页包含：

- 中文 / EN
- 深色 / 浅色
- 背景样式：`流光` / `光环` / `雾面`
- 动效开关
- 模糊强度
- 关于信息
- 默认 HTTP 地址说明

## 怎么用

### WiFi HTTP 模式

1. 手机连接热点：
   `Clight-C3`

2. 密码：
   `clight1234`

3. 打开软件，进入 `控制` 页。

4. 选择：
   `WiFi HTTP`

5. HTTP 地址保持默认：

```text
http://192.168.4.1/api/command
```

6. 选择一个区间，例如 `16-31`。

7. 点击指令按钮，例如 `17`。

预期结果：

- 软件提示发送成功
- ESP32-C3 UART IO0 发出 `0x11`
- WS2812B 绿闪

### BLE 模式

1. 打开软件，进入 `控制` 页。

2. 选择：
   `BLE NUS`

3. 点击：
   `Scan`

4. 连接设备：
   `Clight-C3`

5. 连接成功后点击一个指令按钮，例如 `17`。

预期结果：

- 软件显示 BLE 回包 `OK 17`
- ESP32-C3 UART IO0 发出 `0x11`
- WS2812B 绿闪

### 错误测试

点击：

```text
Test 64
```

预期结果：

- 软件显示失败
- UART 不发送
- WS2812B 红闪

## 默认参数

- WiFi 热点：`Clight-C3`
- WiFi 密码：`clight1234`
- HTTP 默认地址：`http://192.168.4.1/api/command`
- BLE 设备名：`Clight-C3`
- BLE 协议：Nordic UART Service

BLE UUID：

```text
Service: 6e400001-b5a3-f393-e0a9-e50e24dcca9e
RX:      6e400002-b5a3-f393-e0a9-e50e24dcca9e
TX:      6e400003-b5a3-f393-e0a9-e50e24dcca9e
```

## 工具链

当前机器可直接重新构建 APK：

- Flutter: `D:\DevTools\flutter`
- Android SDK: `D:\Android\sdk`
- JDK: `D:\DevTools\jdk-17.0.19.10-hotspot`

一键构建：

```bat
cd /d C:\Users\12715\Desktop\esp32_c3\mobile_app
build_apk.bat
```
