import Cocoa
import FlutterMacOS

/// Desktop window used for development checks: phone-sized, and forwards
/// command-line options (`--screenshot`, `--self-test`) to Dart.
class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let project = FlutterDartProject()
    project.dartEntrypointArguments = Array(CommandLine.arguments.dropFirst())
    let flutterViewController = FlutterViewController(project: project)
    self.contentViewController = flutterViewController
    self.setContentSize(NSSize(width: 400, height: 860))
    self.title = "Bruci"

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
