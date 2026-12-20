import 'package:dbus/dbus.dart';

import '../../../dbus_proxy.dart';

class DesktopSettingsProxy extends DbusProxy {
  static const interface = 'org.jappeos.DesktopSettings1';

  static const kAppearanceWallpaper = 'AppearanceWallpaper';
  static const kAppearanceColorScheme = 'AppearanceColorScheme';
  static const kAppearanceTheme = 'AppearanceTheme';

  DesktopSettingsProxy(
    DBusClient client, {
    String serviceName = 'org.jappeos.DesktopSettings1',
  }) : super(
         client,
         DBusObjectPath('/org/jappeos/DesktopSettings1'),
         serviceName: serviceName,
       );

  Future<void> setAppearanceWallpaper(String wallpaper) =>
      object.setProperty(interface, kAppearanceWallpaper, DBusString(wallpaper));

  Future<void> setAppearanceColorScheme(String colorScheme) =>
      object.setProperty(interface, kAppearanceColorScheme, DBusString(colorScheme));

  Future<void> setAppearanceTheme(String theme) =>
      object.setProperty(interface, kAppearanceTheme, DBusString(theme));

  Future<String> get appearanceWallpaper async =>
      (await object.getProperty(interface, kAppearanceWallpaper)).asString();

  Future<String> get appearanceColorScheme async =>
      (await object.getProperty(interface, kAppearanceColorScheme)).asString();

  Future<String> get appearanceTheme async =>
      (await object.getProperty(interface, kAppearanceTheme)).asString();
}
