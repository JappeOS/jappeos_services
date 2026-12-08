import 'package:dbus/dbus.dart';

import '../../../dbus_proxy.dart';

class DesktopSettingsProxy extends DbusProxy {
  static const interface = 'org.jappeos.DesktopSettings1';

  static const kAppearanceWallpaper = 'AppearanceWallpaper';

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

  Future<String> get appearanceWallpaper async =>
      (await object.getProperty(interface, kAppearanceWallpaper)).asString();
}
