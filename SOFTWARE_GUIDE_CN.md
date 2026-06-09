# 软件使用文档

## 1. 软件位置

源码目录：

```text
C:\Users\12715\Desktop\esp32_c3\mobile_app
```

当前 APK：

```text
C:\Users\12715\Desktop\esp32_c3\release\Clight-Wave-android.apk
```

## 2. 软件用途

`Clight` 是给 ESP32-C3 Clight 网关发命令的手机软件。

支持：

- `WiFi HTTP`
- `BLE NUS`

它会把你点击的命令值发送给 ESP32-C3，ESP32-C3 再通过 UART 发出单字节数据。

## 3. 界面结构

软件采用三页结构：

- `控制`
- `记录`
- `设置`

### 控制

控制页用于发命令。

包含：

- HTTP / BLE 切换
- HTTP 地址输入
- BLE 扫描与连接
- 命令区间切换：`0-15`、`16-31`、`32-47`、`48-63`
- 每屏 16 个命令按钮
- `Test 64`

### 记录

记录页显示最近发送记录：

- 时间
- 通道
- 数值
- 成功 / 失败
- 返回文本

### 设置

设置页包含：

- 语言：`跟随系统 / 中文 / EN`
- 主题：`跟随系统 / 深色 / 浅色`
- 背景：`流光 / 光环 / 雾面`
- 动效开关
- 模糊强度
- About
- HTTP 地址说明

## 4. 重启后会不会丢设置

不会。

当前这些都会保存：

- 语言
- 主题
- 背景样式
- 动效开关
- 模糊强度
- HTTP 地址
- 当前通道
- 当前命令区间

例外：

- BLE 连接状态不会自动恢复
- 日志记录不会跨重启保存

## 5. 桌面图标

桌面图标已使用：

```text
C:\Users\12715\Desktop\esp32_c3\mobile_app\assets\images\clight_logo.png
```

并已同步到：

- Android launcher 图标
- iOS AppIcon 全尺寸图标

桌面名称：

- `Clight`

## 6. 连接方式

### WiFi HTTP

1. 手机连接热点：
   `Clight-C3`

2. 密码：
   `clight1234`

3. 打开软件进入 `控制`

4. 选择：
   `WiFi HTTP`

5. 默认地址：

```text
http://192.168.4.1/api/command
```

6. 点击一个命令，例如 `17`

预期：

- 软件提示发送成功
- ESP32-C3 UART IO0 发出 `0x11`
- WS2812B 绿闪

### BLE

1. 打开软件进入 `控制`

2. 选择：
   `BLE NUS`

3. 点击：
   `Scan`

4. 连接：
   `Clight-C3`

5. 点击一个命令，例如 `17`

预期：

- 软件显示 `OK 17`
- ESP32-C3 UART IO0 发出 `0x11`
- WS2812B 绿闪

## 7. 错误测试

点击：

```text
Test 64
```

预期：

- 软件显示失败
- UART 不发送
- WS2812B 红闪

## 8. 默认参数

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
