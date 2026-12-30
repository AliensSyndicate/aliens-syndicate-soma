import 'package:hugeicons/hugeicons.dart';

typedef Glyph = List<List<dynamic>>;

abstract final class Symbols {
  static const cloudUpload = HugeIcons.strokeRoundedCloudUpload;
  static const showPassword = HugeIcons.strokeRoundedView;
  static const hidePassword = HugeIcons.strokeRoundedViewOff;
  static const down = HugeIcons.strokeRoundedArrowDown01;
  static const home = HugeIcons.strokeRoundedHome01;
  static const calendar = HugeIcons.strokeRoundedCalendar03;
  static const wallet = HugeIcons.strokeRoundedWallet02;
  static const minus = HugeIcons.strokeRoundedMinusSign;
  static const eraseDigit = HugeIcons.strokeRoundedArrowTurnBackward;
  static const scan = HugeIcons.strokeRoundedBarcodeScan;
  static const camera = HugeIcons.strokeRoundedCamera01;
  static const cart = HugeIcons.strokeRoundedShoppingCart02;
  static const torch = HugeIcons.strokeRoundedFlash;
  static const torchOff = HugeIcons.strokeRoundedFlashOff;
  static const gallery = HugeIcons.strokeRoundedImage01;
  static const tools = HugeIcons.strokeRoundedCalculator01;
  static const add = HugeIcons.strokeRoundedAdd01;
  static const prev = HugeIcons.strokeRoundedArrowLeft01;
  static const next = HugeIcons.strokeRoundedArrowRight01;
  static const arrowDown = <List<dynamic>>[
    [
      'path',
      {
        'key': '0',
        'd': 'M12 4V20',
        'stroke': 'currentColor',
        'strokeWidth': '1.5',
        'strokeLinecap': 'round',
        'strokeLinejoin': 'round',
      },
    ],
    [
      'path',
      {
        'key': '1',
        'd': 'M6 14L12 20L18 14',
        'stroke': 'currentColor',
        'strokeWidth': '1.5',
        'strokeLinecap': 'round',
        'strokeLinejoin': 'round',
      },
    ],
  ];
  static const arrowUp = <List<dynamic>>[
    [
      'path',
      {
        'key': '0',
        'd': 'M12 20V4',
        'stroke': 'currentColor',
        'strokeWidth': '1.5',
        'strokeLinecap': 'round',
        'strokeLinejoin': 'round',
      },
    ],
    [
      'path',
      {
        'key': '1',
        'd': 'M6 10L12 4L18 10',
        'stroke': 'currentColor',
        'strokeWidth': '1.5',
        'strokeLinecap': 'round',
        'strokeLinejoin': 'round',
      },
    ],
  ];
  static const income = arrowDown;
  static const expense = arrowUp;
  static const remove = HugeIcons.strokeRoundedDelete02;
  static const edit = HugeIcons.strokeRoundedEdit02;
  static const copy = HugeIcons.strokeRoundedCopy01;
  static const check = HugeIcons.strokeRoundedTick02;
  static const close = HugeIcons.strokeRoundedCancel01;
  static const card = HugeIcons.strokeRoundedCreditCard;
  static const chart = HugeIcons.strokeRoundedChartBarLine;
  static const settings = HugeIcons.strokeRoundedSettings02;
  static const logout = HugeIcons.strokeRoundedLogout03;
  static const more = HugeIcons.strokeRoundedMoreHorizontal;
  static const appearance = HugeIcons.strokeRoundedContrast;
  static const fingerprint = HugeIcons.strokeRoundedFingerPrint;
  static const user = HugeIcons.strokeRoundedUserCircle;
  static const info = HugeIcons.strokeRoundedInformationCircle;
  static const shield = HugeIcons.strokeRoundedShield01;
  static const mail = HugeIcons.strokeRoundedMail01;
  static const google = HugeIcons.strokeRoundedGoogle;
  static const apple = HugeIcons.strokeRoundedApple;
  static const receipt = HugeIcons.strokeRoundedInvoice01;
  static const tag = HugeIcons.strokeRoundedTag01;
  static const car = HugeIcons.strokeRoundedCar01;
  static const bag = HugeIcons.strokeRoundedShoppingBag01;
  static const health = HugeIcons.strokeRoundedHeartCheck;
  static const bank = HugeIcons.strokeRoundedBank;
  static const cartTotal = HugeIcons.strokeRoundedCoins01;
  static const money = HugeIcons.strokeRoundedMoney03;
  static const bell = HugeIcons.strokeRoundedNotification02;
  static const repeat = HugeIcons.strokeRoundedRepeat;
  static const installment = HugeIcons.strokeRoundedPieChart;
  static const entryExpense = HugeIcons.strokeRoundedArrowDown04;
  static const entryIncome = HugeIcons.strokeRoundedArrowUp04;
  static const reminder = HugeIcons.strokeRoundedBell;
  static const planned = HugeIcons.strokeRoundedNote03;
  static const completed = HugeIcons.strokeRoundedCircleCheck;
  static const everything = HugeIcons.strokeRoundedInfinity01;
  static const search = HugeIcons.strokeRoundedSearch01;
  static const history = HugeIcons.strokeRoundedTransactionHistory;
  static const views = [
    HugeIcons.strokeRoundedCalendarDate1,
    HugeIcons.strokeRoundedCalendarRange,
    calendar,
  ];
  static const calculatorMarks = [
    'assets/calculators/promotions.svg',
    'assets/calculators/financing.svg',
    'assets/calculators/payment.svg',
    'assets/calculators/comparison.svg',
    'assets/calculators/fuel.svg',
  ];
  static const calculatorImages = [
    'assets/calculators/promotions.jpg',
    'assets/calculators/financing.jpg',
    'assets/calculators/payment.jpg',
    'assets/calculators/comparison.jpg',
    'assets/calculators/fuel.jpg',
  ];
  static const cartImage = 'assets/calculators/cart.jpg';
  static const cloudImage = 'assets/calculators/cloud.jpg';
  static const firstEntryImage = 'assets/calculators/first_entry.jpg';
  static const calculations = [HugeIcons.strokeRoundedPercent, bank, wallet];
  static const filters = [planned, completed, everything];
  static const tabs = [
    'assets/menu/home.svg',
    'assets/menu/calendario.svg',
    'assets/menu/carteira.svg',
    'assets/menu/carrinho.svg',
    'assets/menu/calculadora.svg',
    'assets/menu/mais.svg',
  ];
  static const tabGlyphs = [
    home,
    calendar,
    wallet,
    cart,
    tools,
    more,
  ];
  static const categories = [home, bag, car, health, money, tag, bank, receipt];
}
