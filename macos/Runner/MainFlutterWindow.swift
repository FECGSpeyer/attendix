import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  /// Name under which macOS remembers size and position of the window.
  private static let frameName = "MainFlutterWindow"

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    // The Flutter template opens at 800 x 600 on every start, which is just
    // above the 768 breakpoint of the desktop layout and forgets how the
    // user left the window. Start at a desktop size that fits the screen,
    // reopen where the window was closed, and do not let it shrink below
    // the narrowest phone layout.
    self.minSize = NSSize(width: 360, height: 560)
    if !self.setFrameUsingName(MainFlutterWindow.frameName) {
      let visible = (self.screen ?? NSScreen.main)?.visibleFrame.size
        ?? NSSize(width: 1280, height: 800)
      self.setContentSize(NSSize(
        width: min(1200, (visible.width * 0.9).rounded()),
        height: min(820, (visible.height * 0.9).rounded())))
      self.center()
    }
    self.setFrameAutosaveName(MainFlutterWindow.frameName)

    RegisterGeneratedPlugins(registry: flutterViewController)
    DocumentOpener.register(with: flutterViewController.engine.binaryMessenger)

    // After a Stimmen export from Sibelius the app comes to the front
    // itself: Sibelius cannot activate an app that already runs, and since
    // macOS 14 only activate(ignoringOtherApps:) works from the background.
    let windowChannel = FlutterMethodChannel(
      name: "de.attendix/window",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    windowChannel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "bringToFront", let window = self else {
        result(FlutterMethodNotImplemented)
        return
      }
      NSApp.unhide(nil)
      if window.isMiniaturized { window.deminiaturize(nil) }
      window.makeKeyAndOrderFront(nil)
      NSApp.activate(ignoringOtherApps: true)
      result(nil)
    }

    super.awakeFromNib()
  }
}

/// Opens a score (Sibelius) or Word file of a Werk in the app that edits it
/// (de.attendix/open_document, lib/core/services/native/document_opener.dart)
/// and shows a downloaded file in the Finder (`reveal`, only inside
/// "Downloads").
///
/// A plain `NSWorkspace.open(url)` hands the file to the app, but when the
/// app already runs (the file is open in it) macOS does not always bring it
/// to the front, so a second click in Attendix looked like nothing happened.
/// Here the file goes to its default app with `activates`, and the app is
/// brought to the front explicitly afterwards (macOS 14 only lets the
/// frontmost app hand over the front, hence `yieldActivation`).
enum DocumentOpener {
  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "de.attendix/open_document", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "open", "reveal":
        guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String
        else {
          result(FlutterError(
            code: "bad_arguments", message: "\(call.method) needs a path", details: nil))
          return
        }
        if call.method == "open" {
          DocumentOpener.openDocument(URL(fileURLWithPath: path), result: result)
        } else {
          // "Im Ordner zeigen" after a download into "Downloads".
          result(DocumentOpener.revealDownload(path))
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Selects the file at [path] in a Finder window, but only an existing
  /// file inside "Downloads" (the app's own and, from the sandbox, the
  /// user's real ~/Downloads); anything else returns false.
  static func revealDownload(_ path: String) -> Bool {
    guard path.hasPrefix("/"), !path.contains("\0") else { return false }
    let file = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath()
    let filePath = file.path
    let roots = downloadsFolders().map { $0.path.hasSuffix("/") ? $0.path : $0.path + "/" }
    guard roots.contains(where: { filePath.hasPrefix($0) }),
      FileManager.default.fileExists(atPath: filePath)
    else { return false }
    NSWorkspace.shared.activateFileViewerSelecting([file])
    return true
  }

  /// "Downloads" as the app sees it (in the sandbox a link from the
  /// container to ~/Downloads) and the real ~/Downloads of the user, both
  /// with symlinks resolved.
  private static func downloadsFolders() -> [URL] {
    var folders: [URL] = FileManager.default
      .urls(for: .downloadsDirectory, in: .userDomainMask)
      .map { $0.standardizedFileURL.resolvingSymlinksInPath() }
    if let home = getpwuid(getuid())?.pointee.pw_dir {
      let real = URL(fileURLWithPath: String(cString: home))
        .appendingPathComponent("Downloads", isDirectory: true)
        .standardizedFileURL.resolvingSymlinksInPath()
      folders.append(real)
    }
    return folders
  }

  private static func openDocument(_ url: URL, result: @escaping FlutterResult) {
    let workspace = NSWorkspace.shared
    guard let appURL = workspace.urlForApplication(toOpen: url) else {
      result(false)
      return
    }
    let configuration = NSWorkspace.OpenConfiguration()
    configuration.activates = true
    configuration.promptsUserIfNeeded = true
    workspace.open([url], withApplicationAt: appURL, configuration: configuration) { app, error in
      DispatchQueue.main.async {
        if let error = error {
          NSLog("[DocumentOpener] %@", error.localizedDescription)
          result(false)
          return
        }
        if let app = app { DocumentOpener.bringToFront(app) }
        result(true)
      }
    }
  }

  private static func bringToFront(_ app: NSRunningApplication) {
    if #available(macOS 14.0, *) {
      NSApp.yieldActivation(to: app)
      app.activate()
    } else {
      app.activate(options: [.activateIgnoringOtherApps])
    }
  }
}
