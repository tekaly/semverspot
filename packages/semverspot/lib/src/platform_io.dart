import 'dart:io';

/// The platform of a VM or a Flutter app (`android`, `linux`...).
String? get currentPlatform {
  var os = Platform.operatingSystem;
  return const ['android', 'ios', 'macos', 'windows', 'linux'].contains(os)
      ? os
      : null;
}
