import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TelefonoAmauta") {
      let channel = FlutterMethodChannel(name: "amauta/telefono", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        guard call.method == "marcar", let number = call.arguments as? String,
              number.range(of: "^[+]?[0-9]{6,15}$", options: .regularExpression) != nil,
              let url = URL(string: "tel:" + number) else {
          result(false)
          return
        }
        UIApplication.shared.open(url, options: [:]) { result($0) }
      }
    }
  }
}
