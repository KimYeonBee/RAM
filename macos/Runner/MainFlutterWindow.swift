import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    BookmarkChannel.register(with: flutterViewController)

    super.awakeFromNib()
  }
}

class BookmarkChannel {
  static let channelName = "com.ram/bookmarks"
  static let bookmarkKey = "diary_folder_bookmark"

  static func register(with controller: FlutterViewController) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: controller.engine.binaryMessenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "saveBookmark":
        guard let path = call.arguments as? String else {
          result(FlutterError(code: "INVALID_ARG", message: "Path required", details: nil))
          return
        }
        saveBookmark(path: path, result: result)
      case "resolveBookmark":
        resolveBookmark(result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func saveBookmark(path: String, result: FlutterResult) {
    let url = URL(fileURLWithPath: path)
    do {
      let data = try url.bookmarkData(
        options: .withSecurityScope,
        includingResourceValuesForKeys: nil,
        relativeTo: nil
      )
      UserDefaults.standard.set(data, forKey: bookmarkKey)
      result(true)
    } catch {
      result(FlutterError(code: "BOOKMARK_ERROR", message: error.localizedDescription, details: nil))
    }
  }

  private static func resolveBookmark(result: FlutterResult) {
    guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else {
      result(nil)
      return
    }

    var isStale = false
    do {
      let url = try URL(
        resolvingBookmarkData: data,
        options: .withSecurityScope,
        relativeTo: nil,
        bookmarkDataIsStale: &isStale
      )

      guard url.startAccessingSecurityScopedResource() else {
        result(nil)
        return
      }

      if isStale {
        if let newData = try? url.bookmarkData(
          options: .withSecurityScope,
          includingResourceValuesForKeys: nil,
          relativeTo: nil
        ) {
          UserDefaults.standard.set(newData, forKey: bookmarkKey)
        }
      }

      result(url.path)
    } catch {
      result(nil)
    }
  }
}
