import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

/// Stands in for the platform side of the url_launcher plugin: it opens
/// nothing and remembers what the app asked for.
///
/// Put it in place with `UrlLauncherPlatform.instance = FakeUrlLauncher()`.
class FakeUrlLauncher extends UrlLauncherPlatform with MockPlatformInterfaceMixin {
  /// Every address the app asked to open, with the way it asked for.
  final List<(String, PreferredLaunchMode)> launched = [];

  /// What the platform answers: whether some app took the address.
  bool opens = true;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launched.add((url, options.mode));
    return opens;
  }
}
