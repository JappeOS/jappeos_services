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
  ColorScheme? _appearanceColorScheme;
  String? _appearanceTheme;
  String? _appearanceLightIconTheme;
  String? _appearanceDarkIconTheme;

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
            );
        _appearanceTheme =
            properties[DesktopSettingsProxy.kAppearanceTheme]?.asString();
        _appearanceLightIconTheme =
            properties[DesktopSettingsProxy.kAppearanceLightIconTheme]?.asString();
        _appearanceDarkIconTheme =
            properties[DesktopSettingsProxy.kAppearanceDarkIconTheme]?.asString();
        notifyListeners();
      },
      onUnavailable: () {
        _appearanceWallpaper = "";
        _appearanceColorScheme = null;
        _appearanceTheme = null;
        _appearanceLightIconTheme = null;
        _appearanceDarkIconTheme = null;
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
  ColorScheme? get appearanceColorScheme => _appearanceColorScheme;
  String? get appearanceTheme => _appearanceTheme;
  String? get appearanceLightIconTheme => _appearanceLightIconTheme;
  String? get appearanceDarkIconTheme => _appearanceDarkIconTheme;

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

  Future<void> setAppearanceTheme(String theme) =>
      _proxy.setAppearanceTheme(theme);

  Future<void> setAppearanceLightIconTheme(String iconTheme) =>
      _proxy.setAppearanceLightIconTheme(iconTheme);

  Future<void> setAppearanceDarkIconTheme(String iconTheme) =>
      _proxy.setAppearanceDarkIconTheme(iconTheme);
}
