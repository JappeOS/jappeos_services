// NOTE: It is recommended to export the main service class and model classes
//       for services.

library jappeos_services;

// Main
export 'src/services/jappeos_service_provider.dart';
export 'src/services/service.dart' show Service;
export 'src/utils/dbus/resource.dart' show ServiceStatus;

// LoggerService
export 'src/services/logger/logger_service.dart';

// PowerManagerService
export 'src/services/power_manager/service/power_manager_service.dart';
export 'src/services/power_manager/model/battery_device.dart';
export 'src/services/power_manager/model/power_action_capability.dart';

// SessionManagerService
export 'src/services/session_manager/service/session_manager_service.dart';
export 'src/services/session_manager/model/session_created_info.dart';
export 'src/services/session_manager/model/session_info.dart';

// AccountManagerService
export 'src/services/account_manager/account_manager_service.dart';

// AuthenticationAgentService
export 'src/services/authentication_agent/service/authentication_agent_service.dart';
export 'src/services/authentication_agent/model/authentication_session.dart';

// NetworkManagerService
export 'src/services/network_manager/service/network_device_controller.dart'
    show WifiAuthException, WifiConnectException;
export 'src/services/network_manager/service/network_manager_service.dart';
export 'src/services/network_manager/model/network_connection.dart';
export 'src/services/network_manager/model/network_device.dart';
export 'src/services/network_manager/model/wifi_access_point.dart';

// InstallerService
export 'src/services/installer/service/installer_service.dart';
export 'src/services/installer/model/install_plan.dart';
export 'src/services/installer/model/install_progress.dart';
export 'src/services/installer/model/install_state.dart';
export 'src/services/installer/model/locale_info.dart';
export 'src/services/installer/model/storage_info.dart';

// AudioService
export 'src/services/audio/service/audio_service.dart';
export 'src/services/audio/model/audio_device.dart';
export 'src/services/audio/model/audio_direction.dart';
export 'src/services/audio/model/audio_stream.dart';

// NotificationManagerService
export 'src/services/notification_manager/service/notification_manager_service.dart';
export 'src/services/notification_manager/model/notification.dart';

// DesktopSettingsService
export 'src/services/desktop_settings/service/desktop_settings_service.dart';
export 'src/services/desktop_settings/model/color_scheme.dart';

// VirtualRealityService
export 'src/services/virtual_reality/service/virtual_reality_service.dart';
export 'src/services/virtual_reality/model/paired_device.dart';
