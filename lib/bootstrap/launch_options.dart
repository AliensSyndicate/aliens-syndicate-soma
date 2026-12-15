class LaunchOptions {
  const LaunchOptions({this.screenshotPath, this.selfTestPath});

  /// `--screenshot <arquivo.png>`: renderiza ~120 frames, salva a janela e encerra.
  final String? screenshotPath;

  /// `--self-test <arquivo.json>`: executa o fluxo principal com entrada simulada,
  /// grava o resultado e encerra.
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
