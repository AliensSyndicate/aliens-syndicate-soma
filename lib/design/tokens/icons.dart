import 'package:hugeicons/hugeicons.dart';

typedef Glyph = List<List<dynamic>>;

abstract final class Symbols {
  static const down = HugeIcons.strokeRoundedArrowDown01;
  static const home = HugeIcons.strokeRoundedHome01;
  static const calendar = HugeIcons.strokeRoundedCalendar03;
  static const wallet = HugeIcons.strokeRoundedWallet02;
  static const cart = HugeIcons.strokeRoundedShoppingCart01;
  static const tools = HugeIcons.strokeRoundedCalculator01;
  static const add = HugeIcons.strokeRoundedAdd01;
  static const prev = HugeIcons.strokeRoundedArrowLeft01;
  static const next = HugeIcons.strokeRoundedArrowRight01;
  static const income = HugeIcons.strokeRoundedArrowDownLeft01;
  static const expense = HugeIcons.strokeRoundedArrowUpRight01;
  static const remove = HugeIcons.strokeRoundedDelete02;
  static const edit = HugeIcons.strokeRoundedEdit02;
  static const check = HugeIcons.strokeRoundedTick02;
  static const close = HugeIcons.strokeRoundedCancel01;
  static const card = HugeIcons.strokeRoundedCreditCard;
  static const chart = HugeIcons.strokeRoundedChartBarLine;
  static const settings = HugeIcons.strokeRoundedSettings02;
  static const assistant = HugeIcons.strokeRoundedAiChat02;
  static const receipt = HugeIcons.strokeRoundedInvoice01;
  static const tag = HugeIcons.strokeRoundedTag01;
  static const car = HugeIcons.strokeRoundedCar01;
  static const bag = HugeIcons.strokeRoundedShoppingBag01;
  static const health = HugeIcons.strokeRoundedHeartCheck;
  static const bank = HugeIcons.strokeRoundedBank;
  static const money = HugeIcons.strokeRoundedMoney03;
  static const bell = HugeIcons.strokeRoundedNotification02;
  static const tabs = [home, calendar, wallet, cart, tools],
      categories = [home, bag, car, health, money, tag, bank, receipt];
}
