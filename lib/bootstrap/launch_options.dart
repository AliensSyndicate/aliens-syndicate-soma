/// Command-line options used by automated checks.
class LaunchOptions {
  const LaunchOptions({this.screenshotPath, this.selfTestPath});

  /// `--screenshot <file.png>`: draw ~120 frames, save the window, exit.
  final String? screenshotPath;

  /// `--self-test <file.json>`: drive the core loop with scripted input,
  /// write the results, exit.
  final String? selfTestPath;

  static const int screenshotFrames = 120;

  static LaunchOptions parse(List<String> args) {
    String? valueOf(String flag) {
      for (int i = 0; i < args.length; i++) {
        if (args[i] == flag && i + 1 < args.length) return args[i + 1];
        if (args[i].startsWith('$flag=')) return args[i].substring(flag.length + 1);
      }
      return null;
    }

    return LaunchOptions(screenshotPath: valueOf('--screenshot'), selfTestPath: valueOf('--self-test'));
  }
}
