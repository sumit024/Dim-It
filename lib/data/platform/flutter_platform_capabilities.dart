import 'package:flutter/foundation.dart';

import '../../domain/services/platform_capabilities.dart';

class FlutterPlatformCapabilities implements PlatformCapabilities {
  @override
  bool get supportsSystemOverlay =>
      defaultTargetPlatform == TargetPlatform.android;
}
