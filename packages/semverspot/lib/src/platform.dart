/// The platform the code runs on, as the api names it.
library;

import 'platform_stub.dart'
    if (dart.library.io) 'platform_io.dart'
    if (dart.library.js_interop) 'platform_web.dart'
    as impl;

/// The platform the code runs on (`android`, `ios`, `web`, `macos`,
/// `windows`, `linux`), or null when the api has no name for it.
String? get semverSpotCurrentPlatform => impl.currentPlatform;
