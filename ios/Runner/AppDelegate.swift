import Flutter
import Photos
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var savedBrightness: CGFloat?
  private let cover = UIView()

  override func application(_ application: UIApplication,
      didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    let controller = window!.rootViewController as! FlutterViewController
    let channel = FlutterMethodChannel(name: "my.simpan/wallet", binaryMessenger: controller.binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, reply in
      guard let self = self else { reply(FlutterMethodNotImplemented); return }
      do {
        let fm = FileManager.default
        switch call.method {
        case "directory":
          let base = try fm.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
          var folder = base.appendingPathComponent("Private", isDirectory: true)
          try fm.createDirectory(at: folder, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.complete])
          var attributes = URLResourceValues()
          attributes.isExcludedFromBackup = true
          try folder.setResourceValues(attributes)
          reply(folder.path)
        case "save":
          guard let png = call.arguments as? FlutterStandardTypedData else {
            reply(FlutterError(code: "platform", message: "Operation failed", details: nil))
            return
          }
          PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
              DispatchQueue.main.async { reply(false) }
              return
            }
            PHPhotoLibrary.shared().performChanges({
              PHAssetCreationRequest.forAsset().addResource(with: .photo, data: png.data, options: nil)
            }) { saved, _ in
              DispatchQueue.main.async {
                reply(saved ? true : FlutterError(code: "platform", message: "Operation failed", details: nil))
              }
            }
          }
        // Only SimpanQR's own pages. The browser goes online, not the app.
        case "page":
          guard let page = call.arguments as? String, ["privacy", "terms", "support"].contains(page),
            let url = URL(string: "https://danishayman.github.io/SimpanQR/\(page).html") else {
            reply(FlutterError(code: "platform", message: "Operation failed", details: nil))
            return
          }
          UIApplication.shared.open(url) { opened in
            reply(opened ? nil : FlutterError(code: "platform", message: "Operation failed", details: nil))
          }
        case "brightness":
          if call.arguments as? Bool == true {
            if self.savedBrightness == nil { self.savedBrightness = UIScreen.main.brightness }
            UIScreen.main.brightness = 1
          } else { self.resetBrightness() }
          reply(nil)
        default: reply(FlutterMethodNotImplemented)
        }
      } catch {
        reply(FlutterError(code: "platform", message: "Operation failed", details: nil))
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
  private func resetBrightness() {
    if let old = savedBrightness { UIScreen.main.brightness = old }
    savedBrightness = nil
  }
  override func applicationWillResignActive(_ application: UIApplication) {
    resetBrightness()
    cover.backgroundColor = UIColor.systemBackground
    cover.frame = window?.bounds ?? .zero
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    window?.addSubview(cover)
    super.applicationWillResignActive(application)
  }
  override func applicationDidBecomeActive(_ application: UIApplication) {
    cover.removeFromSuperview()
    super.applicationDidBecomeActive(application)
  }
}
