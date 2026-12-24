import 'dart:io' show Platform;

/// NATIVE_MISC: host OS is iOS or Android (the installed app).
bool get hostIsNativeMobile => Platform.isIOS || Platform.isAndroid;

/// WINDOWS_APP: host OS is Windows (the installed Windows app).
bool get hostIsWindows => Platform.isWindows;
