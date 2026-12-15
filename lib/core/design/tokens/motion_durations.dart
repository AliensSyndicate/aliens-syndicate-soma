abstract final class MotionDurations {
  static const Duration instant = Duration(milliseconds: 100);
  static const Duration press = Duration(milliseconds: 110);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration normal = Duration(milliseconds: 280);
  static const Duration spring = Duration(milliseconds: 360);
  static const Duration sheetEnter = Duration(milliseconds: 420);
  static const Duration sheetExit = Duration(milliseconds: 240);
  static const Duration pageTransition = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 450);
  static const Duration mapMove = Duration(milliseconds: 600);
  static const Duration pinEntry = Duration(milliseconds: 280);
  static const Duration clusterSwap = Duration(milliseconds: 180);

  /// Limites de duração do deslize de um pin até nova posição (ver
  /// `MapTokens.pinSlideMillisPerMeter`).
  static const Duration pinSlideMin = Duration(milliseconds: 600);
  static const Duration pinSlideMax = Duration(milliseconds: 2000);
  static const Duration carouselAutoAdvance = Duration(seconds: 4);
  static const Duration snackBar = Duration(seconds: 3);
  static const Duration centerToast = Duration(seconds: 2);
}
