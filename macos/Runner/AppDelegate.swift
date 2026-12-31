import Cocoa
import FlutterMacOS
import Sparkle

@main
class AppDelegate: FlutterAppDelegate, NSMenuItemValidation {
  /// Updates the app from the appcast in Info.plist, with Sparkle's own
  /// windows. It checks once a day by itself.
  private let updater = SPUStandardUpdaterController(
    startingUpdater: false, updaterDelegate: nil, userDriverDelegate: nil)

  override func applicationDidFinishLaunching(_ notification: Notification) {
    // A debug build is older than any release, so it would always offer one.
    #if !DEBUG
      updater.startUpdater()
      // At every launch too. This shows a window only if there's an update.
      if updater.updater.automaticallyChecksForUpdates {
        updater.updater.checkForUpdatesInBackground()
      }
    #endif
  }

  /// Homebrew Explorer > Check for Updates… (MainMenu.xib).
  @IBAction func checkForUpdates(_ sender: Any?) {
    updater.checkForUpdates(sender)
  }

  func validateMenuItem(_ item: NSMenuItem) -> Bool {
    // False while a check is already under way, and in debug builds.
    item.action != #selector(checkForUpdates(_:)) || updater.updater.canCheckForUpdates
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
