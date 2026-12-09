import 'package:logging/logging.dart';

import '../../../extensions.dart';
import '../../../logger.dart';
import '../../../utils/dbus/property_watcher.dart';
import '../../service.dart';

import '../dbus/desktop_settings_proxy.dart';
import '../model/color_scheme.dart';

class DesktopSettingsService extends Service {
  final Logger log = createLogger('DesktopSettingsService');
  late final DesktopSettingsProxy _proxy;
  late final DbusPropertyWatcher _properties;
  String _appearanceWallpaper = "";
  ColorScheme _appearanceColorScheme = ColorScheme.light;

  DesktopSettingsService() : super(ServiceType.session) {
    _proxy = DesktopSettingsProxy(client);
    _properties = DbusPropertyWatcher(
      object: _proxy.object,
      interface: DesktopSettingsProxy.interface,
      onChanged: (properties) {
        _appearanceWallpaper =
            properties[DesktopSettingsProxy.kAppearanceWallpaper]?.asString() ??
            "";
        _appearanceColorScheme =
            ColorScheme.values.byNameOrNull(
              properties[DesktopSettingsProxy.kAppearanceColorScheme]?.asString()
              ?? ""
            ) ?? ColorScheme.light;
        notifyListeners();
      },
      onUnavailable: () {
        _appearanceWallpaper = "";
        _appearanceColorScheme = ColorScheme.light;
        notifyListeners();
      },
      onError: _onError,
    );

    initializeResources([
      _properties.resource,
    ]);
  }

  void _onError(Object error, StackTrace stack) {
    if (mounted) log.severe('Desktop settings watch failed', error, stack);
  }

  String get appearanceWallpaper => _appearanceWallpaper;
  ColorScheme get appearanceColorScheme => _appearanceColorScheme;

  @override
  void dispose() {
    _properties.dispose();
    super.dispose();
  }

  // Service property setters

  Future<void> setAppearanceWallpaper([String wallpaper = ""]) =>
      _proxy.setAppearanceWallpaper(wallpaper);

  Future<void> setAppearanceColorScheme(ColorScheme colorScheme) =>
      _proxy.setAppearanceColorScheme(colorScheme.name);
}
