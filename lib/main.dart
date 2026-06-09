import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterBluePlus.setLogLevel(LogLevel.warning, color: false);
  runApp(const ClightGatewayApp());
}

const String kDefaultHttpEndpoint = 'http://192.168.4.1/api/command';
const String kBleDeviceName = 'Clight-C3';
const String kLogoAsset = 'assets/images/clight_logo.png';
const String kGithubAvatarAsset = 'assets/images/github_avatar.jpg';

const String kPrefsLanguageMode = 'prefs.language_mode';
const String kPrefsThemeMode = 'prefs.theme_mode';
const String kPrefsBackgroundStyle = 'prefs.background_style';
const String kPrefsAnimationsEnabled = 'prefs.animations_enabled';
const String kPrefsBlurStrength = 'prefs.blur_strength';
const String kPrefsTransportMode = 'prefs.transport_mode';
const String kPrefsEndpoint = 'prefs.http_endpoint';
const String kPrefsRangeStart = 'prefs.range_start';

final Guid kNusServiceUuid = Guid('6e400001-b5a3-f393-e0a9-e50e24dcca9e');
final Guid kNusRxUuid = Guid('6e400002-b5a3-f393-e0a9-e50e24dcca9e');
final Guid kNusTxUuid = Guid('6e400003-b5a3-f393-e0a9-e50e24dcca9e');

const Color kPrimaryMint = Color(0xFF74F0D2);
const Color kPrimaryTeal = Color(0xFF1EA894);
const Color kColdBlue = Color(0xFF78B0FF);
const Color kWarmAmber = Color(0xFFFFC173);
const Color kWarmCoral = Color(0xFFFF7A64);

enum TransportMode { http, ble }

enum AppLanguage { system, zh, en }

enum AppThemeMode { system, dark, light }

enum BackgroundStyle { liquid, halo, frost }

enum AppSection { control, activity, settings }

class SendResult {
  const SendResult({
    required this.ok,
    required this.response,
  });

  final bool ok;
  final String response;
}

class CommandLogEntry {
  const CommandLogEntry({
    required this.time,
    required this.transport,
    required this.value,
    required this.ok,
    required this.response,
  });

  final DateTime time;
  final String transport;
  final int value;
  final bool ok;
  final String response;
}

class Strings {
  const Strings(this.language);

  final AppLanguage language;

  bool get isZh => language == AppLanguage.zh;

  String get appTitle => 'Clight';
  String get appTagline => isZh ? '\u7f51\u5173\u63a7\u5236' : 'Gateway console';
  String get control => isZh ? '\u63a7\u5236' : 'Control';
  String get activity => isZh ? '\u8bb0\u5f55' : 'Activity';
  String get settings => isZh ? '\u8bbe\u7f6e' : 'Settings';
  String get settingsTitle => settings;
  String get transport => isZh ? '\u8fde\u63a5\u65b9\u5f0f' : 'Transport';
  String get ble => 'BLE';
  String get endpoint => isZh ? 'HTTP \u5730\u5740' : 'HTTP endpoint';
  String get bleStatus => isZh ? '\u84dd\u7259\u72b6\u6001' : 'BLE status';
  String get hotspot => isZh ? '\u70ed\u70b9' : 'Hotspot';
  String get logs => isZh ? '\u65e5\u5fd7' : 'Logs';
  String get languageTitle => isZh ? '\u8bed\u8a00' : 'Language';
  String get themeTitle => isZh ? '\u4e3b\u9898' : 'Theme';
  String get backgroundTitle => isZh ? '\u80cc\u666f' : 'Background';
  String get motionTitle => isZh ? '\u52a8\u6548' : 'Motion';
  String get blurTitle => isZh ? '\u6a21\u7cca' : 'Blur';
  String get aboutTitle => isZh ? '\u5173\u4e8e' : 'About';
  String get chinese => isZh ? '\u4e2d\u6587' : 'ZH';
  String get english => 'EN';
  String get followSystem => isZh ? '\u8ddf\u968f\u7cfb\u7edf' : 'System';
  String get dark => isZh ? '\u6df1\u8272' : 'Dark';
  String get light => isZh ? '\u6d45\u8272' : 'Light';
  String get motionOn => isZh ? '\u5f00' : 'On';
  String get motionOff => isZh ? '\u5173' : 'Off';
  String get disconnect => isZh ? '\u65ad\u5f00' : 'Disconnect';
  String get clear => isZh ? '\u6e05\u7a7a' : 'Clear';
  String get scan => isZh ? '\u626b\u63cf' : 'Scan';
  String get scanning => isZh ? '\u626b\u63cf\u4e2d' : 'Scanning';
  String get idle => isZh ? '\u7a7a\u95f2' : 'Idle';
  String get test64 => isZh ? '\u6d4b\u8bd5 64' : 'Test 64';
  String get range => isZh ? '\u533a\u95f4' : 'Range';
  String get endpointHint => kDefaultHttpEndpoint;
  String get transportDeckTitle =>
      isZh ? '\u8fde\u63a5\u4e0e\u5730\u5740' : 'Transport & endpoint';
  String get transportDeckSubtitle => isZh
      ? '\u53ef\u5728 WiFi HTTP \u548c BLE NUS \u4e4b\u95f4\u5207\u6362\uff0c\u4e5f\u53ef\u4ee5\u624b\u52a8\u4fee\u6539 HTTP \u5730\u5740\u3002'
      : 'Switch between hotspot HTTP and BLE NUS. The endpoint can be edited for LAN use.';
  String get commandDeckTitle =>
      isZh ? '\u547d\u4ee4\u533a' : 'Command panel';
  String get commandDeckSubtitle => isZh
      ? '\u6bcf\u7ec4\u663e\u793a 16 \u4e2a\u547d\u4ee4\uff0c\u8986\u76d6 0..63 \u5168\u90e8\u5355\u5b57\u8282\u6307\u4ee4\u3002'
      : 'Send 0..63 commands in groups of 16.';
  String get endpointNote => isZh
      ? '\u9ed8\u8ba4\u70ed\u70b9\u5730\u5740\u662f 192.168.4.1\u3002'
      : 'Default hotspot endpoint is 192.168.4.1.';
  String get resetEndpoint =>
      isZh ? '\u6062\u590d\u9ed8\u8ba4' : 'Reset endpoint';
  String get noLogs => isZh
      ? '\u8fd8\u6ca1\u6709\u53d1\u9001\u8bb0\u5f55\u3002'
      : 'No activity yet.';
  String get noLogsHint => isZh
      ? '\u53d1\u9001\u4efb\u610f\u547d\u4ee4\u540e\uff0c\u8fd9\u91cc\u4f1a\u8bb0\u5f55\u56de\u5305\u548c\u7ed3\u679c\u3002'
      : 'Responses and send results will appear here.';
  String get settingsHint => isZh
      ? '\u53ef\u5728\u8fd9\u91cc\u8c03\u6574\u8bed\u8a00\u3001\u4e3b\u9898\u3001\u80cc\u666f\u548c\u52a8\u6548\u3002'
      : 'Adjust language, theme, background, and motion.';
  String get aboutBody => isZh
      ? 'Clight \u7528\u4e8e\u5411 ESP32-C3 Clight \u7f51\u5173\u53d1\u9001 0..63 \u7684\u5355\u5b57\u8282\u547d\u4ee4\u3002'
      : 'Clight sends raw 0..63 single-byte commands to the ESP32-C3 Clight gateway.';
  String get preparingScan =>
      isZh ? '\u51c6\u5907\u626b\u63cf' : 'Preparing scan';
  String get disconnected =>
      isZh ? '\u5df2\u65ad\u5f00' : 'Disconnected';
  String get bleNotSupported => isZh
      ? '\u5f53\u524d\u8bbe\u5907\u4e0d\u652f\u6301 BLE\u3002'
      : 'This device does not support BLE.';
  String get blePermissionDenied => isZh
      ? '\u84dd\u7259\u672a\u6253\u5f00\u6216\u6743\u9650\u672a\u6388\u4e88\u3002'
      : 'Bluetooth is off or permissions are denied.';
  String get bleNotConnected => isZh
      ? '\u84dd\u7259\u672a\u8fde\u63a5\uff0c\u8bf7\u5148\u626b\u63cf Clight-C3\u3002'
      : 'BLE is not connected. Scan Clight-C3 first.';
  String get nusServiceMissing => isZh
      ? '\u6ca1\u6709\u627e\u5230 Nordic UART Service\u3002'
      : 'Nordic UART Service not found.';
  String get nusCharacteristicMissing => isZh
      ? 'NUS RX/TX \u7279\u5f81\u4e0d\u5b8c\u6574\u3002'
      : 'NUS RX/TX characteristics are incomplete.';
  String get sendFailed =>
      isZh ? '\u53d1\u9001\u5931\u8d25' : 'Send failed';

  String modeLabel(TransportMode mode) {
    switch (mode) {
      case TransportMode.http:
        return 'WiFi HTTP';
      case TransportMode.ble:
        return isZh ? '\u84dd\u7259 NUS' : 'BLE NUS';
    }
  }

  String sectionLabel(AppSection section) {
    switch (section) {
      case AppSection.control:
        return control;
      case AppSection.activity:
        return activity;
      case AppSection.settings:
        return settings;
    }
  }

  String backgroundLabel(BackgroundStyle style) {
    switch (style) {
      case BackgroundStyle.liquid:
        return isZh ? '\u6d41\u5149' : 'Liquid';
      case BackgroundStyle.halo:
        return isZh ? '\u5149\u73af' : 'Halo';
      case BackgroundStyle.frost:
        return isZh ? '\u96fe\u9762' : 'Frost';
    }
  }

  String recentTitle(int count) {
    return isZh
        ? '\u53d1\u9001\u8bb0\u5f55  $count'
        : 'Recent transmissions  $count';
  }

  String recentSubtitle(int count) {
    return isZh
        ? '\u663e\u793a $count \u6761\u6765\u81ea HTTP / BLE \u7684\u53d1\u9001\u7ed3\u679c\u3002'
        : 'Showing $count HTTP / BLE results.';
  }

  String rangeValue(int start) => '$start-${start + 15}';

  String sentValue(int value) =>
      isZh ? '\u5df2\u53d1\u9001 $value' : 'Sent $value';
  String scanFailed(Object error) =>
      isZh ? '\u626b\u63cf\u5931\u8d25: $error' : 'Scan failed: $error';
  String scanningName(String name) =>
      isZh ? '\u626b\u63cf $name' : 'Scanning $name';
  String noDeviceFound(String name) =>
      isZh ? '\u672a\u627e\u5230 $name' : 'No $name device found';
  String connectingName(String name) =>
      isZh ? '\u8fde\u63a5 $name' : 'Connecting $name';
  String connectedName(String name) =>
      isZh ? '\u5df2\u8fde\u63a5 $name' : 'Connected to $name';
  String connectionFailed(Object error) =>
      isZh ? '\u8fde\u63a5\u5931\u8d25: $error' : 'Connection failed: $error';
}

T _parseEnumByName<T extends Enum>(
  Iterable<T> values,
  String? name,
  T fallback,
) {
  if (name == null) {
    return fallback;
  }
  for (final T value in values) {
    if (value.name == name) {
      return value;
    }
  }
  return fallback;
}

class ClightGatewayApp extends StatefulWidget {
  const ClightGatewayApp({super.key});

  @override
  State<ClightGatewayApp> createState() => _ClightGatewayAppState();
}

class _ClightGatewayAppState extends State<ClightGatewayApp>
    with WidgetsBindingObserver {
  AppLanguage _languageMode = AppLanguage.system;
  AppThemeMode _themeMode = AppThemeMode.system;
  BackgroundStyle _backgroundStyle = BackgroundStyle.liquid;
  bool _animationsEnabled = true;
  double _blurStrength = 1.0;
  TransportMode _transportMode = TransportMode.http;
  String _endpoint = kDefaultHttpEndpoint;
  int _rangeStart = 0;
  bool _prefsLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPrefs();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (_languageMode == AppLanguage.system && mounted) {
      setState(() {});
    }
  }

  Future<void> _loadPrefs() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) {
      return;
    }
    setState(() {
      _languageMode = _parseEnumByName(
        AppLanguage.values,
        prefs.getString(kPrefsLanguageMode),
        AppLanguage.system,
      );
      _themeMode = _parseEnumByName(
        AppThemeMode.values,
        prefs.getString(kPrefsThemeMode),
        AppThemeMode.system,
      );
      _backgroundStyle = _parseEnumByName(
        BackgroundStyle.values,
        prefs.getString(kPrefsBackgroundStyle),
        BackgroundStyle.liquid,
      );
      _animationsEnabled = prefs.getBool(kPrefsAnimationsEnabled) ?? true;
      _blurStrength = prefs.getDouble(kPrefsBlurStrength) ?? 1.0;
      _transportMode = _parseEnumByName(
        TransportMode.values,
        prefs.getString(kPrefsTransportMode),
        TransportMode.http,
      );
      _endpoint = prefs.getString(kPrefsEndpoint) ?? kDefaultHttpEndpoint;
      _rangeStart = prefs.getInt(kPrefsRangeStart) ?? 0;
      _prefsLoaded = true;
    });
  }

  Future<void> _saveString(String key, String value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  Future<void> _saveBool(String key, bool value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _saveDouble(String key, double value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(key, value);
  }

  Future<void> _saveInt(String key, int value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, value);
  }

  AppLanguage get _effectiveLanguage {
    if (_languageMode == AppLanguage.zh || _languageMode == AppLanguage.en) {
      return _languageMode;
    }
    final Locale locale = WidgetsBinding.instance.platformDispatcher.locale;
    return locale.languageCode.toLowerCase().startsWith('zh')
        ? AppLanguage.zh
        : AppLanguage.en;
  }

  ThemeMode get _effectiveThemeMode {
    switch (_themeMode) {
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.light:
        return ThemeMode.light;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_prefsLoaded) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return MaterialApp(
      title: 'Clight',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: _effectiveThemeMode,
      locale: _languageMode == AppLanguage.system
          ? null
          : Locale(_languageMode == AppLanguage.zh ? 'zh' : 'en'),
      home: GatewayHomePage(
        language: _effectiveLanguage,
        languageMode: _languageMode,
        themeMode: _themeMode,
        backgroundStyle: _backgroundStyle,
        animationsEnabled: _animationsEnabled,
        blurStrength: _blurStrength,
        transportMode: _transportMode,
        endpoint: _endpoint,
        rangeStart: _rangeStart,
        onLanguageChanged: (AppLanguage value) {
          setState(() {
            _languageMode = value;
          });
          _saveString(kPrefsLanguageMode, value.name);
        },
        onThemeModeChanged: (AppThemeMode value) {
          setState(() {
            _themeMode = value;
          });
          _saveString(kPrefsThemeMode, value.name);
        },
        onBackgroundStyleChanged: (BackgroundStyle value) {
          setState(() {
            _backgroundStyle = value;
          });
          _saveString(kPrefsBackgroundStyle, value.name);
        },
        onAnimationsEnabledChanged: (bool value) {
          setState(() {
            _animationsEnabled = value;
          });
          _saveBool(kPrefsAnimationsEnabled, value);
        },
        onBlurStrengthChanged: (double value) {
          setState(() {
            _blurStrength = value;
          });
          _saveDouble(kPrefsBlurStrength, value);
        },
        onTransportModeChanged: (TransportMode value) {
          setState(() {
            _transportMode = value;
          });
          _saveString(kPrefsTransportMode, value.name);
        },
        onEndpointChanged: (String value) {
          setState(() {
            _endpoint = value;
          });
          _saveString(kPrefsEndpoint, value);
        },
        onRangeStartChanged: (int value) {
          setState(() {
            _rangeStart = value;
          });
          _saveInt(kPrefsRangeStart, value);
        },
      ),
    );
  }
}

ThemeData _buildTheme(Brightness brightness) {
  final bool isDark = brightness == Brightness.dark;
  final ColorScheme base = ColorScheme.fromSeed(
    seedColor: kPrimaryMint,
    brightness: brightness,
  );

  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: Colors.transparent,
    colorScheme: base.copyWith(
      primary: kPrimaryMint,
      secondary: kWarmAmber,
      surface: isDark ? const Color(0xFF121A24) : const Color(0xFFF7FCFC),
      surfaceContainerHighest:
          isDark ? const Color(0x44192634) : const Color(0xBFE8F6F5),
      outline: isDark ? const Color(0x55A4F6DF) : const Color(0x55A7CFC8),
      outlineVariant:
          isDark ? const Color(0x3385DCCD) : const Color(0x4499B7B2),
      onSurface: isDark ? const Color(0xFFDCEBE8) : const Color(0xFF10202A),
      onSurfaceVariant:
          isDark ? const Color(0xFF8FA7A5) : const Color(0xFF58706F),
      error: const Color(0xFFFF7676),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor:
          isDark ? const Color(0xFFDCEBE8) : const Color(0xFF10202A),
      centerTitle: false,
    ),
    iconTheme: IconThemeData(
      color: isDark ? const Color(0xFFDCEBE8) : const Color(0xFF10202A),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? const Color(0x1AFFFFFF) : const Color(0x66FFFFFF),
      hintStyle: TextStyle(
        color: isDark ? const Color(0xFF8FA7A5) : const Color(0xFF58706F),
      ),
      labelStyle: TextStyle(
        color: isDark ? const Color(0xFF8FA7A5) : const Color(0xFF58706F),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0x33000000)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: isDark ? const Color(0x33B7FFF0) : const Color(0x55A6D4CD),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: kPrimaryMint, width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 16,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStateProperty.all(
          BorderSide(
            color: isDark ? const Color(0x44B8FFF0) : const Color(0x55A7DAD1),
          ),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor:
          isDark ? const Color(0xEE0D151D) : const Color(0xEEF7FFFF),
      contentTextStyle: TextStyle(
        color: isDark ? const Color(0xFFDCEBE8) : const Color(0xFF10202A),
      ),
    ),
    textTheme: TextTheme(
      headlineMedium: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        color: isDark ? const Color(0xFFDCEBE8) : const Color(0xFF10202A),
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: isDark ? const Color(0xFFDCEBE8) : const Color(0xFF10202A),
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: isDark ? const Color(0xFFDCEBE8) : const Color(0xFF10202A),
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        color: isDark ? const Color(0xFFDCEBE8) : const Color(0xFF21333B),
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        color: isDark ? const Color(0xFF8FA7A5) : const Color(0xFF58706F),
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        color: isDark ? const Color(0xFF8FA7A5) : const Color(0xFF58706F),
      ),
    ),
    useMaterial3: true,
  );
}

class GatewayHomePage extends StatefulWidget {
  const GatewayHomePage({
    super.key,
    required this.language,
    required this.languageMode,
    required this.themeMode,
    required this.backgroundStyle,
    required this.animationsEnabled,
    required this.blurStrength,
    required this.transportMode,
    required this.endpoint,
    required this.rangeStart,
    required this.onLanguageChanged,
    required this.onThemeModeChanged,
    required this.onBackgroundStyleChanged,
    required this.onAnimationsEnabledChanged,
    required this.onBlurStrengthChanged,
    required this.onTransportModeChanged,
    required this.onEndpointChanged,
    required this.onRangeStartChanged,
  });

  final AppLanguage language;
  final AppLanguage languageMode;
  final AppThemeMode themeMode;
  final BackgroundStyle backgroundStyle;
  final bool animationsEnabled;
  final double blurStrength;
  final TransportMode transportMode;
  final String endpoint;
  final int rangeStart;
  final ValueChanged<AppLanguage> onLanguageChanged;
  final ValueChanged<AppThemeMode> onThemeModeChanged;
  final ValueChanged<BackgroundStyle> onBackgroundStyleChanged;
  final ValueChanged<bool> onAnimationsEnabledChanged;
  final ValueChanged<double> onBlurStrengthChanged;
  final ValueChanged<TransportMode> onTransportModeChanged;
  final ValueChanged<String> onEndpointChanged;
  final ValueChanged<int> onRangeStartChanged;

  @override
  State<GatewayHomePage> createState() => _GatewayHomePageState();
}

class _GatewayHomePageState extends State<GatewayHomePage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _httpEndpointController =
      TextEditingController(text: kDefaultHttpEndpoint);
  final http.Client _httpClient = http.Client();

  late final AnimationController _motionController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 22),
  );

  late TransportMode _mode = widget.transportMode;
  AppSection _section = AppSection.control;
  final List<CommandLogEntry> _logs = <CommandLogEntry>[];
  int? _busyValue;
  late int _rangeStart = widget.rangeStart;

  StreamSubscription<List<ScanResult>>? _scanSubscription;
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;
  StreamSubscription<List<int>>? _notifySubscription;
  BluetoothDevice? _bleDevice;
  BluetoothCharacteristic? _bleRx;
  BluetoothCharacteristic? _bleTx;
  Completer<String>? _bleResponseCompleter;
  bool _bleScanning = false;
  bool _bleConnecting = false;
  bool _bleConnected = false;
  String _bleStatus = 'Idle';

  Strings get t => Strings(widget.language);
  bool get _isBusy => _busyValue != null;
  Color get _modeAccent =>
      _mode == TransportMode.http ? kColdBlue : kPrimaryMint;
  double get _panelBlur => 24 * widget.blurStrength;

  @override
  void initState() {
    super.initState();
    _httpEndpointController.text = widget.endpoint;
    _syncMotion();
  }

  @override
  void didUpdateWidget(covariant GatewayHomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animationsEnabled != widget.animationsEnabled) {
      _syncMotion();
    }
    if (oldWidget.language != widget.language) {
      setState(() {
        if (!_bleConnected && !_bleScanning && !_bleConnecting) {
          _bleStatus = t.idle;
        }
      });
    }
    if (oldWidget.endpoint != widget.endpoint &&
        _httpEndpointController.text != widget.endpoint) {
      _httpEndpointController.text = widget.endpoint;
    }
    if (oldWidget.transportMode != widget.transportMode &&
        _mode != widget.transportMode) {
      _mode = widget.transportMode;
    }
    if (oldWidget.rangeStart != widget.rangeStart &&
        _rangeStart != widget.rangeStart) {
      _rangeStart = widget.rangeStart;
    }
  }

  void _syncMotion() {
    if (widget.animationsEnabled) {
      if (!_motionController.isAnimating) {
        _motionController.repeat();
      }
    } else {
      _motionController.stop();
      _motionController.value = 0;
    }
  }

  @override
  void dispose() {
    _motionController.dispose();
    _httpEndpointController.dispose();
    _httpClient.close();
    _scanSubscription?.cancel();
    _connectionSubscription?.cancel();
    _notifySubscription?.cancel();
    _bleDevice?.disconnect();
    super.dispose();
  }

  Future<void> _sendCommand(int value) async {
    if (_isBusy) {
      return;
    }

    setState(() {
      _busyValue = value;
    });

    final String transport = t.modeLabel(_mode);
    try {
      final SendResult result = _mode == TransportMode.http
          ? await _sendHttpCommand(value)
          : await _sendBleCommand(value);
      _addLog(
        value: value,
        transport: transport,
        ok: result.ok,
        response: result.response,
      );
      _showSnack(result.ok ? t.sentValue(value) : t.sendFailed, result.ok);
    } catch (error) {
      _addLog(
        value: value,
        transport: transport,
        ok: false,
        response: error.toString(),
      );
      _showSnack(t.sendFailed, false);
    } finally {
      if (mounted) {
        setState(() {
          _busyValue = null;
        });
      }
    }
  }

  Future<SendResult> _sendHttpCommand(int value) async {
    final Uri uri = Uri.parse(_httpEndpointController.text.trim());
    final http.Response response = await _httpClient
        .post(
          uri,
          headers: const <String, String>{'Content-Type': 'text/plain'},
          body: value.toString(),
        )
        .timeout(const Duration(seconds: 5));

    final String body = response.body.trim();
    bool ok = response.statusCode >= 200 && response.statusCode < 300;
    String readable = 'HTTP ${response.statusCode}: $body';

    try {
      final Object? decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        ok = ok && decoded['ok'] == true;
        readable = 'HTTP ${response.statusCode}: ${jsonEncode(decoded)}';
      }
    } catch (_) {
      // Keep raw response body when JSON parsing fails.
    }

    return SendResult(ok: ok, response: readable);
  }

  Future<SendResult> _sendBleCommand(int value) async {
    if (!_bleConnected || _bleRx == null || _bleTx == null) {
      throw StateError(t.bleNotConnected);
    }

    final Completer<String> completer = Completer<String>();
    _bleResponseCompleter = completer;

    await _bleRx!.write(utf8.encode(value.toString()), withoutResponse: false);
    final String response = await completer.future.timeout(
      const Duration(seconds: 3),
      onTimeout: () => 'timeout waiting for BLE notify',
    );

    if (identical(_bleResponseCompleter, completer)) {
      _bleResponseCompleter = null;
    }

    return SendResult(
      ok: response.trim().startsWith('OK '),
      response: response.trim(),
    );
  }

  Future<void> _scanAndConnectBle() async {
    if (_bleScanning || _bleConnecting || _bleConnected) {
      return;
    }

    setState(() {
      _bleStatus = t.preparingScan;
      _bleScanning = true;
    });

    try {
      await _requestBlePermissions();

      if (!await FlutterBluePlus.isSupported) {
        throw StateError(t.bleNotSupported);
      }

      await FlutterBluePlus.adapterState
          .where(
            (BluetoothAdapterState state) =>
                state == BluetoothAdapterState.on,
          )
          .first
          .timeout(
            const Duration(seconds: 8),
            onTimeout: () => throw TimeoutException(t.blePermissionDenied),
          );

      await FlutterBluePlus.stopScan();
      await _scanSubscription?.cancel();

      _scanSubscription = FlutterBluePlus.onScanResults.listen(
        (List<ScanResult> results) {
          for (final ScanResult result in results) {
            final String name = result.advertisementData.advName.isNotEmpty
                ? result.advertisementData.advName
                : result.device.platformName;
            if (name == kBleDeviceName && !_bleConnecting && !_bleConnected) {
              _connectToBleDevice(result.device);
              break;
            }
          }
        },
        onError: (Object error) {
          if (mounted) {
            setState(() {
              _bleStatus = t.scanFailed(error);
            });
          }
        },
      );

      setState(() {
        _bleStatus = t.scanningName(kBleDeviceName);
      });

      await FlutterBluePlus.startScan(
        withNames: <String>[kBleDeviceName],
        timeout: const Duration(seconds: 8),
      );
      await FlutterBluePlus.isScanning
          .where((bool scanning) => !scanning)
          .first;

      if (mounted && !_bleConnected && !_bleConnecting) {
        setState(() {
          _bleStatus = t.noDeviceFound(kBleDeviceName);
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _bleStatus = error.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _bleScanning = false;
        });
      }
    }
  }

  Future<void> _connectToBleDevice(BluetoothDevice device) async {
    if (_bleConnecting || _bleConnected) {
      return;
    }

    final String displayName =
        device.platformName.isEmpty ? device.remoteId.str : device.platformName;

    setState(() {
      _bleConnecting = true;
      _bleStatus = t.connectingName(displayName);
    });

    try {
      await FlutterBluePlus.stopScan();
      await device.connect(timeout: const Duration(seconds: 12));

      await _connectionSubscription?.cancel();
      _connectionSubscription = device.connectionState.listen(
        (BluetoothConnectionState state) {
          if (!mounted) {
            return;
          }
          if (state == BluetoothConnectionState.disconnected) {
            setState(() {
              _bleConnected = false;
              _bleRx = null;
              _bleTx = null;
              _bleStatus = t.disconnected;
            });
          }
        },
      );

      final List<BluetoothService> services = await device.discoverServices();
      BluetoothService? nusService;
      for (final BluetoothService service in services) {
        if (service.uuid == kNusServiceUuid) {
          nusService = service;
          break;
        }
      }
      if (nusService == null) {
        throw StateError(t.nusServiceMissing);
      }

      BluetoothCharacteristic? rx;
      BluetoothCharacteristic? tx;
      for (final BluetoothCharacteristic characteristic
          in nusService.characteristics) {
        if (characteristic.uuid == kNusRxUuid) {
          rx = characteristic;
        } else if (characteristic.uuid == kNusTxUuid) {
          tx = characteristic;
        }
      }
      if (rx == null || tx == null) {
        throw StateError(t.nusCharacteristicMissing);
      }

      await _notifySubscription?.cancel();
      _notifySubscription = tx.onValueReceived.listen(_handleBleNotify);
      device.cancelWhenDisconnected(_notifySubscription!);
      await tx.setNotifyValue(true);

      if (mounted) {
        setState(() {
          _bleDevice = device;
          _bleRx = rx;
          _bleTx = tx;
          _bleConnected = true;
          _bleStatus = t.connectedName(kBleDeviceName);
        });
      }
    } catch (error) {
      await device.disconnect();
      if (mounted) {
        setState(() {
          _bleConnected = false;
          _bleRx = null;
          _bleTx = null;
          _bleStatus = t.connectionFailed(error);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _bleConnecting = false;
          _bleScanning = false;
        });
      }
    }
  }

  void _handleBleNotify(List<int> value) {
    final String text = utf8.decode(value, allowMalformed: true).trim();
    final Completer<String>? completer = _bleResponseCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete(text);
      return;
    }

    _addLog(
      value: -1,
      transport: t.modeLabel(TransportMode.ble),
      ok: text.startsWith('OK '),
      response: 'notify: $text',
    );
  }

  Future<void> _disconnectBle() async {
    await FlutterBluePlus.stopScan();
    await _scanSubscription?.cancel();
    await _notifySubscription?.cancel();
    await _connectionSubscription?.cancel();
    await _bleDevice?.disconnect();
    if (mounted) {
      setState(() {
        _bleDevice = null;
        _bleRx = null;
        _bleTx = null;
        _bleConnected = false;
        _bleScanning = false;
        _bleConnecting = false;
        _bleStatus = t.idle;
      });
    }
  }

  Future<void> _requestBlePermissions() async {
    if (!Platform.isAndroid) {
      return;
    }
    await <Permission>[
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();
  }

  void _addLog({
    required int value,
    required String transport,
    required bool ok,
    required String response,
  }) {
    if (!mounted) {
      return;
    }
    setState(() {
      _logs.insert(
        0,
        CommandLogEntry(
          time: DateTime.now(),
          transport: transport,
          value: value,
          ok: ok,
          response: response,
        ),
      );
      if (_logs.length > 80) {
        _logs.removeRange(80, _logs.length);
      }
    });
  }

  void _showSnack(String message, bool ok) {
    if (!mounted) {
      return;
    }
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color color = ok ? kPrimaryMint : kWarmCoral;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: <Widget>[
            Icon(
              ok ? Icons.check_circle_rounded : Icons.error_outline_rounded,
              color: color,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: dark
                      ? const Color(0xFFDCEBE8)
                      : const Color(0xFF10202A),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: _BackdropScene(
              animation: _motionController,
              dark: dark,
              style: widget.backgroundStyle,
              animationsEnabled: widget.animationsEnabled,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? const <Color>[
                          Color(0xA5071017),
                          Color(0xBF03070C),
                          Color(0xE003060A),
                        ]
                      : const <Color>[
                          Color(0x66FFFFFF),
                          Color(0xBFF2FBFA),
                          Color(0xCCEAF5F2),
                        ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                  child: _buildTopBar(),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: IndexedStack(
                    index: _section.index,
                    children: <Widget>[
                      _buildControlPage(),
                      _buildActivityPage(),
                      _buildSettingsPage(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: dark
            ? const Color(0xCC101821)
            : const Color(0xEEF8FFFF),
        selectedIndex: _section.index,
        onDestinationSelected: (int index) {
          setState(() {
            _section = AppSection.values[index];
          });
        },
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: const Icon(Icons.tune_rounded),
            label: t.control,
          ),
          NavigationDestination(
            icon: const Icon(Icons.track_changes_rounded),
            label: t.activity,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_suggest_rounded),
            label: t.settings,
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: <Widget>[
        _LogoOrb(
          child: Image.asset(
            kLogoAsset,
            width: 60,
            height: 60,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.blur_on_rounded,
              size: 32,
              color: kPrimaryMint,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                t.appTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                t.sectionLabel(_section),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: _modeAccent,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildControlPage() {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: <Widget>[
        _GlassPanel(
          blurSigma: _panelBlur,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                t.transportDeckTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                t.transportDeckSubtitle,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              SegmentedButton<TransportMode>(
                segments: <ButtonSegment<TransportMode>>[
                  ButtonSegment<TransportMode>(
                    value: TransportMode.http,
                    label: Text(t.modeLabel(TransportMode.http)),
                    icon: const Icon(Icons.wifi_rounded),
                  ),
                  ButtonSegment<TransportMode>(
                    value: TransportMode.ble,
                    label: Text(t.modeLabel(TransportMode.ble)),
                    icon: const Icon(Icons.bluetooth_rounded),
                  ),
                ],
                selected: <TransportMode>{_mode},
                onSelectionChanged: (Set<TransportMode> selection) {
                  setState(() {
                    _mode = selection.first;
                  });
                  widget.onTransportModeChanged(selection.first);
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _httpEndpointController,
                keyboardType: TextInputType.url,
                onChanged: widget.onEndpointChanged,
                decoration: InputDecoration(
                  labelText: t.endpoint,
                  hintText: t.endpointHint,
                  prefixIcon: const Icon(Icons.language_rounded),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                t.endpointNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              _buildBlePanel(),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _GlassPanel(
          blurSigma: _panelBlur,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          t.commandDeckTitle,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          t.commandDeckSubtitle,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _isBusy ? null : () => _sendCommand(64),
                    icon: const Icon(Icons.report_gmailerrorred_rounded),
                    label: Text(t.test64),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildRangeSelector(),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 16,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.05,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final int value = _rangeStart + index;
                  return _CommandTile(
                    index: value,
                    active: _busyValue == value,
                    disabled: _isBusy && _busyValue != value,
                    onTap: _isBusy ? null : () => _sendCommand(value),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBlePanel() {
    final bool busy = _bleScanning || _bleConnecting;
    return _GlassPanel(
      padding: const EdgeInsets.all(16),
      blurSigma: _panelBlur * 0.7,
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: <Color>[
                  _bleConnected
                      ? kPrimaryMint.withOpacity(0.92)
                      : kWarmCoral.withOpacity(0.9),
                  _bleConnected
                      ? kColdBlue.withOpacity(0.75)
                      : const Color(0xFFCC4B52),
                ],
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: (_bleConnected ? kPrimaryMint : kWarmCoral)
                      .withOpacity(0.28),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Icon(
              _bleConnected
                  ? Icons.bluetooth_connected_rounded
                  : Icons.bluetooth_searching_rounded,
              color: const Color(0xFF041115),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  t.bleStatus,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  _bleStatus,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (_bleConnected)
            OutlinedButton.icon(
              onPressed: _disconnectBle,
              icon: const Icon(Icons.link_off_rounded),
              label: Text(t.disconnect),
            )
          else
            FilledButton.icon(
              onPressed: busy ? null : _scanAndConnectBle,
              style: FilledButton.styleFrom(
                backgroundColor: kPrimaryMint,
                foregroundColor: const Color(0xFF051411),
              ),
              icon: busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.radar_rounded),
              label: Text(busy ? t.scanning : t.scan),
            ),
        ],
      ),
    );
  }

  Widget _buildActivityPage() {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: <Widget>[
        _GlassPanel(
          blurSigma: _panelBlur,
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      t.recentTitle(_logs.length),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      t.recentSubtitle(_logs.length),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _logs.isEmpty
                    ? null
                    : () {
                        setState(_logs.clear);
                      },
                icon: const Icon(Icons.delete_sweep_outlined),
                label: Text(t.clear),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_logs.isEmpty)
          _GlassPanel(
            blurSigma: _panelBlur * 0.7,
            child: Row(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: const Color(0x221AFFD4),
                  ),
                  child: const Icon(
                    Icons.auto_graph_rounded,
                    color: kPrimaryMint,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    '${t.noLogs} ${t.noLogsHint}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          )
        else
          ..._logs.map(_buildLogRow),
      ],
    );
  }

  Widget _buildSettingsPage() {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: <Widget>[
        _GlassPanel(
          blurSigma: _panelBlur,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                t.settingsTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                t.settingsHint,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SettingsSection(
          title: t.languageTitle,
          child: _MiniSelector<AppLanguage>(
            title: t.languageTitle,
            values: const <AppLanguage>[
              AppLanguage.system,
              AppLanguage.zh,
              AppLanguage.en,
            ],
            selected: widget.languageMode,
            labelBuilder: (AppLanguage value) {
              switch (value) {
                case AppLanguage.system:
                  return t.followSystem;
                case AppLanguage.zh:
                  return t.chinese;
                case AppLanguage.en:
                  return t.english;
              }
            },
            onChanged: widget.onLanguageChanged,
          ),
        ),
        const SizedBox(height: 14),
        _SettingsSection(
          title: t.themeTitle,
          child: _MiniSelector<AppThemeMode>(
            title: t.themeTitle,
            values: const <AppThemeMode>[
              AppThemeMode.system,
              AppThemeMode.dark,
              AppThemeMode.light,
            ],
            selected: widget.themeMode,
            labelBuilder: (AppThemeMode value) {
              switch (value) {
                case AppThemeMode.system:
                  return t.followSystem;
                case AppThemeMode.dark:
                  return t.dark;
                case AppThemeMode.light:
                  return t.light;
              }
            },
            onChanged: widget.onThemeModeChanged,
          ),
        ),
        const SizedBox(height: 14),
        _SettingsSection(
          title: t.backgroundTitle,
          subtitle: t.settingsHint,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: BackgroundStyle.values.map((BackgroundStyle style) {
              return ChoiceChip(
                label: Text(t.backgroundLabel(style)),
                selected: style == widget.backgroundStyle,
                onSelected: (_) => widget.onBackgroundStyleChanged(style),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        _SettingsSection(
          title: t.motionTitle,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: widget.animationsEnabled,
            onChanged: widget.onAnimationsEnabledChanged,
            title: Text(
              widget.animationsEnabled ? t.motionOn : t.motionOff,
            ),
          ),
        ),
        const SizedBox(height: 14),
        _SettingsSection(
          title: t.blurTitle,
          subtitle: '${widget.blurStrength.toStringAsFixed(1)}x',
          child: Slider(
            value: widget.blurStrength,
            min: 0.4,
            max: 1.8,
            divisions: 14,
            onChanged: widget.onBlurStrengthChanged,
          ),
        ),
        const SizedBox(height: 14),
        _SettingsSection(
          title: t.endpoint,
          subtitle: t.endpointNote,
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _httpEndpointController.text,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () {
                  _httpEndpointController.text = kDefaultHttpEndpoint;
                  widget.onEndpointChanged(kDefaultHttpEndpoint);
                  setState(() {});
                },
                child: Text(t.resetEndpoint),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SettingsSection(
          title: t.aboutTitle,
          subtitle: t.aboutBody,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  _MetricPill(
                    icon: Icons.memory_rounded,
                    label: 'Target',
                    value: 'ESP32-C3',
                    accent: kColdBlue,
                  ),
                  _MetricPill(
                    icon: Icons.bluetooth_audio_rounded,
                    label: 'BLE',
                    value: 'NUS',
                    accent: kPrimaryMint,
                  ),
                  _MetricPill(
                    icon: Icons.code_rounded,
                    label: 'Byte',
                    value: '0x00..0x3F',
                    accent: kWarmAmber,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      kGithubAvatarAsset,
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Cloud-Lightning',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'github.com/Cloud-Lightning',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRangeSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <int>[0, 16, 32, 48].map((int start) {
        return ChoiceChip(
          label: Text('${t.range} ${t.rangeValue(start)}'),
          selected: start == _rangeStart,
          onSelected: (_) {
            setState(() {
              _rangeStart = start;
            });
            widget.onRangeStartChanged(start);
          },
        );
      }).toList(),
    );
  }

  Widget _buildLogRow(CommandLogEntry entry) {
    final Color accent = entry.ok ? kPrimaryMint : kWarmCoral;
    final String time =
        '${entry.time.hour.toString().padLeft(2, '0')}:${entry.time.minute.toString().padLeft(2, '0')}:${entry.time.second.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _GlassPanel(
        blurSigma: _panelBlur * 0.6,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  colors: <Color>[
                    accent.withOpacity(0.92),
                    accent.withOpacity(0.46),
                  ],
                ),
              ),
              child: Icon(
                entry.ok ? Icons.check_rounded : Icons.close_rounded,
                color: const Color(0xFF041115),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    entry.value >= 0
                        ? '$time   ${entry.transport}   ${entry.value}'
                        : '$time   ${entry.transport}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    entry.response,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniSelector<T> extends StatelessWidget {
  const _MiniSelector({
    required this.title,
    required this.values,
    required this.selected,
    required this.labelBuilder,
    required this.onChanged,
  });

  final String title;
  final List<T> values;
  final T selected;
  final String Function(T value) labelBuilder;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: dark ? const Color(0x22111B23) : const Color(0x73FFFFFF),
        border: Border.all(
          color: dark ? const Color(0x30D8FFF5) : const Color(0x55B5DCD6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(width: 10),
            Wrap(
              spacing: 8,
              children: values.map((T value) {
                final bool active = value == selected;
                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => onChanged(value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: active
                          ? (dark
                              ? const Color(0x551B7A70)
                              : const Color(0xFFDBFFF7))
                          : Colors.transparent,
                      border: Border.all(
                        color: active
                            ? kPrimaryMint.withOpacity(0.65)
                            : (dark
                                ? const Color(0x33C6FFF1)
                                : const Color(0x55C6DFD9)),
                      ),
                    ),
                    child: Text(
                      labelBuilder(value),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: active
                                ? (dark
                                    ? const Color(0xFFE8FFFB)
                                    : const Color(0xFF0E2A28))
                                : null,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w500,
                          ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0x1AFFFFFF)
            : const Color(0x85FFFFFF),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0x22E5FFF7)
              : const Color(0x40AFD8D2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (subtitle != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _LogoOrb extends StatelessWidget {
  const _LogoOrb({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: dark
              ? const <Color>[
                  Color(0x3346FFF0),
                  Color(0x66448EFF),
                  Color(0x445BFFB0),
                ]
              : const <Color>[
                  Color(0x88FFFFFF),
                  Color(0x66A0E7FF),
                  Color(0x66ABFFF0),
                ],
        ),
        border: Border.all(
          color: dark ? const Color(0x55DFFFF2) : const Color(0x80B7E9E3),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: kPrimaryMint.withOpacity(dark ? 0.24 : 0.14),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: dark ? const Color(0x22111B23) : const Color(0x73FFFFFF),
        border: Border.all(color: accent.withOpacity(0.28)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 16, color: accent),
            const SizedBox(width: 8),
            Text(
              '$label  $value',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: _contextText(context),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({
    required this.color,
    required this.active,
  });

  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? color : color.withOpacity(0.35),
        boxShadow: active
            ? <BoxShadow>[
                BoxShadow(
                  color: color.withOpacity(0.42),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
    );
  }
}

class _GlassPanel extends StatelessWidget {
  const _GlassPanel({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.blurSigma = 24,
    this.radius = 28,
  });

  final Widget child;
  final EdgeInsets padding;
  final double blurSigma;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? const <Color>[
                      Color(0xA913212D),
                      Color(0x8A111924),
                    ]
                  : const <Color>[
                      Color(0xDDFBFFFF),
                      Color(0xC4EDF8F6),
                    ],
            ),
            border: Border.all(
              color: dark
                  ? const Color(0x33E5FFF7)
                  : const Color(0x55B0DDD7),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: dark
                    ? Colors.black.withOpacity(0.2)
                    : const Color(0x22001820),
                blurRadius: 24,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _CommandTile extends StatelessWidget {
  const _CommandTile({
    required this.index,
    required this.active,
    required this.disabled,
    required this.onTap,
  });

  final int index;
  final bool active;
  final bool disabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final double band = (index % 8) / 7;
    final Color leading = Color.lerp(kPrimaryTeal, kColdBlue, band)!;
    final Color trailing = Color.lerp(kWarmAmber, kPrimaryMint, band)!;

    return AnimatedScale(
      duration: const Duration(milliseconds: 220),
      scale: active ? 0.96 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? <Color>[
                        leading.withOpacity(disabled ? 0.16 : 0.28),
                        trailing.withOpacity(disabled ? 0.1 : 0.22),
                        const Color(0xAA0A1218),
                      ]
                    : <Color>[
                        Colors.white.withOpacity(0.92),
                        leading.withOpacity(disabled ? 0.09 : 0.17),
                        trailing.withOpacity(disabled ? 0.05 : 0.12),
                      ],
              ),
              border: Border.all(
                color: active
                    ? kPrimaryMint.withOpacity(0.82)
                    : (dark
                        ? const Color(0x2DE5FFF7)
                        : const Color(0x55B2DED7)),
              ),
              boxShadow: active
                  ? <BoxShadow>[
                      BoxShadow(
                        color: kPrimaryMint.withOpacity(0.26),
                        blurRadius: 18,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: Stack(
              children: <Widget>[
                Positioned(
                  top: -18,
                  right: -12,
                  child: Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: <Color>[
                          Colors.white.withOpacity(dark ? 0.18 : 0.42),
                          Colors.white.withOpacity(0),
                        ],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: active
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              index.toString().padLeft(2, '0'),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontSize: 22),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '0x${index.toRadixString(16).padLeft(2, '0').toUpperCase()}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackdropScene extends StatelessWidget {
  const _BackdropScene({
    required this.animation,
    required this.dark,
    required this.style,
    required this.animationsEnabled,
  });

  final Animation<double> animation;
  final bool dark;
  final BackgroundStyle style;
  final bool animationsEnabled;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (BuildContext context, Widget? child) {
        final double t = animationsEnabled ? animation.value * math.pi * 2 : 0;
        return Stack(
          children: <Widget>[
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: _backgroundBaseColors(),
                  ),
                ),
              ),
            ),
            if (style == BackgroundStyle.liquid) ..._buildLiquidBlobs(t),
            if (style == BackgroundStyle.halo) ..._buildHaloBlobs(t),
            if (style == BackgroundStyle.frost) ..._buildFrostScene(t),
          ],
        );
      },
    );
  }

  List<Color> _backgroundBaseColors() {
    switch (style) {
      case BackgroundStyle.liquid:
        return dark
            ? const <Color>[
                Color(0xFF10202B),
                Color(0xFF09141D),
                Color(0xFF04080E),
              ]
            : const <Color>[
                Color(0xFFF7FFFE),
                Color(0xFFEAF8F7),
                Color(0xFFE4F3F2),
              ];
      case BackgroundStyle.halo:
        return dark
            ? const <Color>[
                Color(0xFF0B111D),
                Color(0xFF11111D),
                Color(0xFF06080F),
              ]
            : const <Color>[
                Color(0xFFFDFEFF),
                Color(0xFFF1F6FF),
                Color(0xFFEAF4F7),
              ];
      case BackgroundStyle.frost:
        return dark
            ? const <Color>[
                Color(0xFF10161C),
                Color(0xFF0A0F14),
                Color(0xFF04070A),
              ]
            : const <Color>[
                Color(0xFFFFFFFF),
                Color(0xFFF7FBFB),
                Color(0xFFEDF6F5),
              ];
    }
  }

  List<Widget> _buildLiquidBlobs(double t) {
    return <Widget>[
      _blob(
        left: -120 + math.sin(t * 0.7) * 50,
        top: 40 + math.cos(t * 0.8) * 24,
        size: 280,
        colors: dark
            ? const <Color>[Color(0xAA34E7D2), Color(0x0034E7D2)]
            : const <Color>[Color(0x6634E7D2), Color(0x0034E7D2)],
        blur: 82,
      ),
      _blob(
        right: -110 + math.cos(t * 0.9) * 40,
        top: 120 + math.sin(t * 0.6) * 36,
        size: 320,
        colors: dark
            ? const <Color>[Color(0x887AA0FF), Color(0x007AA0FF)]
            : const <Color>[Color(0x667AA0FF), Color(0x007AA0FF)],
        blur: 95,
      ),
      _blob(
        left: 40 + math.cos(t * 1.2) * 26,
        bottom: -120 + math.sin(t * 0.75) * 34,
        size: 360,
        colors: dark
            ? const <Color>[Color(0x66FFC477), Color(0x00FFC477)]
            : const <Color>[Color(0x55FFC477), Color(0x00FFC477)],
        blur: 112,
      ),
      _blob(
        right: 10 + math.sin(t * 1.05) * 32,
        bottom: 120 + math.cos(t * 0.55) * 30,
        size: 260,
        colors: dark
            ? const <Color>[Color(0x66FF7D66), Color(0x00FF7D66)]
            : const <Color>[Color(0x44FF7D66), Color(0x00FF7D66)],
        blur: 80,
      ),
    ];
  }

  List<Widget> _buildHaloBlobs(double t) {
    return <Widget>[
      _ring(
        left: -40 + math.sin(t * 0.5) * 18,
        top: 80 + math.cos(t * 0.8) * 20,
        size: 320,
        color: dark ? const Color(0x6E7AF3DA) : const Color(0x558BE4D9),
      ),
      _ring(
        right: -60 + math.cos(t * 0.6) * 24,
        top: 210 + math.sin(t * 0.4) * 18,
        size: 250,
        color: dark ? const Color(0x6677B6FF) : const Color(0x5587B7FF),
      ),
      _blob(
        left: 140 + math.cos(t * 0.7) * 12,
        bottom: 30 + math.sin(t * 0.8) * 16,
        size: 300,
        colors: dark
            ? const <Color>[Color(0x40FFD27B), Color(0x00FFD27B)]
            : const <Color>[Color(0x36FFD27B), Color(0x00FFD27B)],
        blur: 120,
      ),
    ];
  }

  List<Widget> _buildFrostScene(double t) {
    return <Widget>[
      _blob(
        left: -30 + math.sin(t * 0.3) * 8,
        top: 50,
        size: 420,
        colors: dark
            ? const <Color>[Color(0x4045FFF2), Color(0x0045FFF2)]
            : const <Color>[Color(0x33BDEFE7), Color(0x00BDEFE7)],
        blur: 140,
      ),
      _blob(
        right: -70 + math.cos(t * 0.45) * 10,
        bottom: -40,
        size: 460,
        colors: dark
            ? const <Color>[Color(0x3077B6FF), Color(0x0077B6FF)]
            : const <Color>[Color(0x28B4CFFF), Color(0x00B4CFFF)],
        blur: 150,
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(
            painter: _GridGlowPainter(
              dark: dark,
              phase: animationsEnabled ? t : 0,
            ),
          ),
        ),
      ),
    ];
  }

  Widget _blob({
    double? left,
    double? right,
    double? top,
    double? bottom,
    required double size,
    required List<Color> colors,
    required double blur,
  }) {
    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      child: IgnorePointer(
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: colors),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ring({
    double? left,
    double? right,
    double? top,
    double? bottom,
    required double size,
    required Color color,
  }) {
    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 16),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: color.withOpacity(0.22),
                blurRadius: 28,
                spreadRadius: 4,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GridGlowPainter extends CustomPainter {
  const _GridGlowPainter({
    required this.dark,
    required this.phase,
  });

  final bool dark;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = dark
          ? const Color(0x14FFFFFF)
          : const Color(0x220A2830);

    const double spacing = 42;
    for (double x = -spacing; x < size.width + spacing; x += spacing) {
      final double offset = math.sin(phase + x * 0.01) * 4;
      canvas.drawLine(
        Offset(x + offset, 0),
        Offset(x - offset, size.height),
        linePaint,
      );
    }
    for (double y = -spacing; y < size.height + spacing; y += spacing) {
      final double offset = math.cos(phase + y * 0.01) * 4;
      canvas.drawLine(
        Offset(0, y + offset),
        Offset(size.width, y - offset),
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GridGlowPainter oldDelegate) {
    return oldDelegate.dark != dark || oldDelegate.phase != phase;
  }
}

Color _contextText(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFDCEBE8)
      : const Color(0xFF10202A);
}
