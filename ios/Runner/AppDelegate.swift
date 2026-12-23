import Flutter
import UIKit
import WidgetKit

// Mirrors the type the Deck widget reads.
private struct Face: Codable {
  let png: Data
  let logo: Data?
  let bank: String
  let start, end, ink: Int
  let national: Bool
}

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
        case "brightness":
          if call.arguments as? Bool == true {
            if self.savedBrightness == nil { self.savedBrightness = UIScreen.main.brightness }
            UIScreen.main.brightness = 1
          } else { self.resetBrightness() }
          reply(nil)
        case "widgets":
          guard let base = fm.containerURL(forSecurityApplicationGroupIdentifier: "group.my.simpan.simpanqr") else {
            reply(FlutterError(code: "group", message: "Missing App Group", details: nil)); return
          }
          var folder = base.appendingPathComponent("Display", isDirectory: true)
          try fm.createDirectory(at: folder, withIntermediateDirectories: true)
          var attributes = URLResourceValues()
          attributes.isExcludedFromBackup = true
          try folder.setResourceValues(attributes)
          var cards = [[Face]](repeating: [], count: 3)
          for row in call.arguments as? [[String: Any]] ?? [] {
            guard let png = row["png"] as? FlutterStandardTypedData else { continue }
            let face = Face(png: png.data, logo: (row["logo"] as? FlutterStandardTypedData)?.data,
              bank: row["bank"] as? String ?? "", start: row["start"] as? Int ?? 0,
              end: row["end"] as? Int ?? 0, ink: row["ink"] as? Int ?? 0xffffff,
              national: row["national"] as? Bool ?? false)
            for i in row["lists"] as? [Int] ?? [] where cards.indices.contains(i) {
              cards[i].append(face)
            }
          }
          let data = try PropertyListEncoder().encode(cards)
          try data.write(to: folder.appendingPathComponent("codes"), options: [.atomic,.completeFileProtection])
          WidgetCenter.shared.reloadAllTimelines()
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
