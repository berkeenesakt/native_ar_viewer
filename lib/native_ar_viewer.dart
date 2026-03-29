import 'native_ar_viewer_platform_interface.dart';

class NativeArViewer {
  static Future<bool?> launchAR(String url, {double scale = 1.0}) async {
    return await NativeArViewerPlatform.instance.launchAR(url, scale: scale);
  }
}
