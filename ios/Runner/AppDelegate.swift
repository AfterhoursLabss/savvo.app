import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    excludeDataFromICloudBackup()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Keeps payments on this iPhone: the Documents folder (which holds
  /// savvo.sqlite) is marked "do not back up", so it is never copied to
  /// iCloud. Savvo's own opt-in backup will replace this later.
  private func excludeDataFromICloudBackup() {
    guard var docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
    else { return }
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try? docs.setResourceValues(values)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerAppInfo(engineBridge.pluginRegistry)
  }

  /// Channel `com.oxvishall.savvo/app_info`: `version` returns the bundle's
  /// version and build number, for Settings > About.
  private func registerAppInfo(_ registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SavvoAppInfo") else { return }
    let channel = FlutterMethodChannel(
      name: "com.oxvishall.savvo/app_info", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "version" else { return result(FlutterMethodNotImplemented) }
      let info = Bundle.main.infoDictionary ?? [:]
      result([
        "name": info["CFBundleShortVersionString"] as? String ?? "",
        "build": info["CFBundleVersion"] as? String ?? "",
      ])
    }
  }
}
