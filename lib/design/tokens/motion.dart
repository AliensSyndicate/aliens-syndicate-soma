abstract final class Motion {
  static const syncing = Duration(milliseconds: 700);
  // Tempo que um código precisa sair de vista para ser lido de novo.
  static const rescan = Duration(seconds: 2);
  static const cartRemoval = Duration(seconds: 3);
  static const slide = Duration(milliseconds: 280);
  static const elastic = Duration(milliseconds: 420);
  static const quick = Duration(milliseconds: 160),
      sheet = Duration(milliseconds: 260),
      message = Duration(seconds: 4),
      undo = Duration(seconds: 30);

  /// Velocidade de arraste (px por ms) que fecha o sheet mesmo abaixo da distância.
  static const double fling = .7;
}
