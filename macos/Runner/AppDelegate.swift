import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  /// Automated checks start the app with these options; it must not steal
  /// focus from the person using the computer.
  private var isAutomatedRun: Bool {
    CommandLine.arguments.contains { $0.hasPrefix("--screenshot") || $0.hasPrefix("--self-test") }
  }

  override func applicationWillFinishLaunching(_ notification: Notification) {
    if isAutomatedRun {
      NSApp.setActivationPolicy(.accessory)
    }
    super.applicationWillFinishLaunching(notification)
  }

  override func applicationDidFinishLaunching(_ notification: Notification) {
    if isAutomatedRun {
      for window in NSApp.windows {
        window.orderFrontRegardless()
      }
    }
    super.applicationDidFinishLaunching(notification)
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
