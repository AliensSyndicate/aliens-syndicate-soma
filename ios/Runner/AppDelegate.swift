import AVFoundation
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Sem isso o iOS não mostra a notificação com o app aberto.
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "soma/permissions",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "status":
        guard let args = call.arguments as? [String: Any],
              let name = args["permission"] as? String else {
          result(FlutterError(code: "invalid_args", message: "Missing permission", details: nil))
          return
        }
        Self.permissionStatus(name, completion: result)
      case "request":
        guard let args = call.arguments as? [String: Any],
              let name = args["permission"] as? String else {
          result(FlutterError(code: "invalid_args", message: "Missing permission", details: nil))
          return
        }
        Self.requestPermission(name, completion: result)
      case "openSettings":
        guard let url = URL(string: UIApplication.openSettingsURLString) else {
          result(false)
          return
        }
        DispatchQueue.main.async {
          UIApplication.shared.open(url, options: [:]) { opened in
            result(opened)
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func permissionStatus(_ name: String, completion: @escaping FlutterResult) {
    switch name {
    case "notifications":
      UNUserNotificationCenter.current().getNotificationSettings { settings in
        let status: String
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
          status = "granted"
        case .denied:
          status = "permanentlyDenied"
        case .notDetermined:
          status = "denied"
        @unknown default:
          status = "denied"
        }
        DispatchQueue.main.async { completion(status) }
      }
    case "camera":
      let status: String
      switch AVCaptureDevice.authorizationStatus(for: .video) {
      case .authorized:
        status = "granted"
      case .denied, .restricted:
        status = "permanentlyDenied"
      case .notDetermined:
        status = "denied"
      @unknown default:
        status = "denied"
      }
      completion(status)
    default:
      completion("denied")
    }
  }

  private static func requestPermission(_ name: String, completion: @escaping FlutterResult) {
    switch name {
    case "notifications":
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
        DispatchQueue.main.async {
          completion(granted ? "granted" : "permanentlyDenied")
        }
      }
    case "camera":
      AVCaptureDevice.requestAccess(for: .video) { granted in
        DispatchQueue.main.async {
          completion(granted ? "granted" : "permanentlyDenied")
        }
      }
    default:
      completion("denied")
    }
  }
}
