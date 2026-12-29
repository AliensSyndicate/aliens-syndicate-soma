import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'app_update.dart';

import '../design/ui.dart';
import '../features/calendar/calendar.dart';
import '../features/statement/categories.dart';
import '../features/statement/statement.dart';
import '../features/finance/data/store.dart';
import '../features/finance/domain/ledger.dart';
import '../features/finance/domain/dates.dart';
import '../features/finance/presentation/editor.dart';
import '../features/finance/presentation/management.dart';
import '../features/calculators/simulations.dart';
import '../features/home/balance.dart';
import '../features/home/home.dart';
import '../features/home/recent.dart';
import '../features/home/search.dart';
import '../features/shopping/cart.dart';
import '../features/shopping/page.dart';
import '../features/calculators/page.dart';
import '../features/calculators/copy.dart';
import '../features/auth/account.dart';
import '../features/notifications/background_settle.dart';
import '../features/settings/settings.dart';
import '../features/settings/settings_page.dart';

class Shell extends StatefulWidget {
  final Store store;
  final Account? account;
  final Sync? sync;
  final CartStore? carts;
  final AppUpdateService? updateService;
  const Shell(
    this.store,
    this.account,
    this.sync, {
    super.key,
    this.carts,
    this.updateService,
  });
  @override
  State<Shell> createState() => ShellState();
}

class ShellState extends State<Shell>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  int tab = 0, filter = 0, calculation = -1;
  final calculatorForms = <(int, String), GlobalKey<CalculatorFormState>>{};
  GlobalKey<CalculatorFormState> calculatorForm(int mode) =>
      calculatorForms.putIfAbsent((mode, currency), GlobalKey.new);
  final calculatorCarts = <(int, String), ValueNotifier<VoidCallback?>>{};
  ValueNotifier<VoidCallback?> calculatorCart(int mode) =>
      calculatorCarts.putIfAbsent((mode, currency), () => ValueNotifier(null));
  DateTime date = day(DateTime.now());
  late final CartStore carts = widget.carts ?? CartStore();
  int previousTab = 0;
  late final entrance = AnimationController(
    vsync: this,
    value: 1,
    duration: Motion.elastic,
  );
  int direction = 1, fromTab = 0;

  // Toda troca de aba passa por aqui, venha do menu ou de um atalho.
  @override
  void setState(VoidCallback fn) {
    final before = tab;
    super.setState(fn);
    if (tab == before) return;
    fromTab = before;
    direction = TabBarMenu.position(tab) > TabBarMenu.position(before) ? 1 : -1;
    entrance.forward(from: 0);
  }

  void openSettings() {
    if (tab != 5) previousTab = tab;
    navigators[(5, 0)]?.currentState?.popUntil((route) => route.isFirst);
    setState(() => tab = 5);
  }

  Settings settingsPanel() =>
      Settings(store, carts, widget.sync, widget.account, currency, (v) {
        store.box.put('currency', v);
        setState(() => currency = v);
      });
  Store get store => widget.store;
  late String currency = store.box.get('currency') ?? 'BRL';
  late final AppUpdateTracker appUpdate = AppUpdateTracker(
    widget.updateService ??
        resolveAppUpdateService(isAndroid: !kIsWeb && Platform.isAndroid),
  );
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    store.reminders?.action.addListener(notification);
    unawaited(appUpdate.refresh());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) notification();
    });
  }

  @override
  void dispose() {
    appUpdate.dispose();
    entrance.dispose();
    store.reminders?.action.removeListener(notification);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(appUpdate.refresh());
      widget.sync?.run();
      store.schedule();
      setState(() {});
    }
  }

  Future<void> notification() async {
    final response = store.reminders?.action.value;
    if (response == null) return;
    store.reminders?.action.value = null;
    try {
      final id = response.payload;
      if (response.actionId == settleAction && id != null) {
        await store.settle(id);
      } else if (mounted) {
        setState(() => tab = 2);
      }
    } catch (_) {
      if (mounted) message(context, S.error, status: MessageStatus.error);
    }
  }

  // Cada aba visitada mantém suas rotas. Calculadoras têm formulários independentes.
  final navigators = <(int, int), GlobalKey<NavigatorState>>{};
  (int, int) get branch => (tab, tab == 4 ? calculation : 0);
  NavigatorState get active => navigators[branch]!.currentState!;

  Future<bool> edit(Bill b, [Frequency frequency = Frequency.monthly]) async =>
      await active.push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => Editor(store, b, frequency: frequency),
        ),
      ) ??
      false;
  bool creating = false;
  Future<void> create() async {
    setState(() => tab = 2);
    if (creating) return;
    creating = true;
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (mounted && tab == 2) {
        await edit(Bill('', 0, day(DateTime.now()), currency: currency));
      }
    } finally {
      creating = false;
    }
  }

  final shoppingKey = GlobalKey<ShoppingState>();

  void createCart() {
    setState(() => tab = 3);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => shoppingKey.currentState?.create(),
    );
  }

  // Período escolhido no calendário; nulo mostra o mês inteiro.
  DateTime? pickFrom, pickTo;
  void choose(DateTime d) => setState(() {
    date = d;
    pickFrom = pickTo = null;
  });
  void chooseCart(String id) {
    setState(() => tab = 3);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => shoppingKey.currentState?.selectCart(id),
    );
  }

  void openSimulation(FinancingSimulation item) {
    setState(() {
      tab = 4;
      calculation = item.mode;
    });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => calculatorForm(item.mode).currentState?.load(item),
    );
  }

  void openExpenses(DateTime start, DateTime end) {
    List<Occurrence> rows() => store.book.range(start, end, currency: currency);
    void push(WidgetBuilder builder) => active.push(
      MaterialPageRoute<void>(
        builder: (_) => ListenableBuilder(
          listenable: store,
          builder: (context, _) => builder(context),
        ),
      ),
    );
    push(
      (_) => ExpensesPage(
        rows(),
        currency,
        (name) => push((_) => CategoryDetail(name, rows(), currency)),
      ),
    );
  }

  void open(Occurrence o) => openEntry(active.overlay!.context, store, o);
  Widget page(int tab, int calculator) {
    final book = store.book;
    return switch (tab) {
      1 => _TabbedPage(
        title: S.dates,
        labels: [S.resumo],
        tabs: false,
        index: 0,
        onChanged: (_) {},
        builder: (context, _) {
          final from = pickFrom;
          final to = pickTo;
          final start = from ?? month(date);
          final end = to == null ? month(date, 1) : addDays(to, 1);
          final monthName = DateFormat("MMMM 'de' yyyy", 'pt_BR').format(date);
          final firstDay = from ?? month(date);
          final lastDay = to ?? addDays(month(date, 1), -1);
          final today = day(DateTime.now());
          // Com dias escolhidos, o título da navegação mostra o período; sem eles, o mês.
          final label = from == null
              ? monthName
              : firstDay == lastDay
              ? relativeDate(firstDay, today)
              : '${relativeDate(firstDay, today)} – ${relativeDate(lastDay, today)}';
          return Resumo(
            book,
            start,
            end,
            currency,
            open,
            onCategories: () => openExpenses(start, end),
            navigation: PeriodNav(
              label: label,
              onPrevious: () => choose(moveDate(date, 2, -1)),
              onNext: () => choose(moveDate(date, 2, 1)),
              onTitle: () async {
                final range = await pickCalendarPeriod(
                  context,
                  book,
                  currency,
                  date,
                  from: from,
                  to: to,
                );
                if (range == null || !mounted) return;
                setState(() {
                  date = range.start;
                  final wholeMonth =
                      range.start == month(date) &&
                      range.end == addDays(month(date, 1), -1);
                  pickFrom = wholeMonth ? null : range.start;
                  pickTo = wholeMonth ? null : range.end;
                });
              },
            ),
          );
        },
      ),
      2 => _TabbedPage(
        title: S.accounts,
        labels: S.filters,
        index: filter,
        onChanged: (v) => setState(() => filter = v),
        create: create,
        builder: (context, i) =>
            Management(store, date, currency, choose, open, edit, filter: i),
      ),
      3 => Shopping(carts, store, key: shoppingKey, currency: currency),
      _ => Calculators(
        box: store.box,
        carts: carts,
        cartAction: calculator < 0 ? null : calculatorCart(calculator),
        currency: currency,
        mode: calculator,
        onMode: (i) => setState(() => calculation = i),
        onEntry: (total) => edit(
          Bill(
            Copy.fuelEntry,
            total,
            day(DateTime.now()),
            currency: currency,
            category: Copy.fuelEntry,
          ),
          Frequency.once,
        ),
        formKey: calculator < 0 ? null : calculatorForm(calculator),
      ),
    };
  }

  TabBarMenu menu() => TabBarMenu(
    onCalendar: (_) => setState(() => tab = 1),
    onCalculation: (i) => setState(() {
      tab = 4;
      calculation = i;
    }),
    newEntry: create,
    newCart: createCart,
    openSettings: openSettings,
    onFilter: (value) {
      setState(() {
        tab = 2;
        filter = value;
      });
    },
    tab: tab,
    from: fromTab,
    motion: entrance,
    onSelect: (index) => setState(() => tab = index),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      navigators.putIfAbsent(branch, () => GlobalKey<NavigatorState>());
      return Stack(
        fit: StackFit.expand,
        children: [
          for (final index in navigators.keys)
            Offstage(
              key: ValueKey(index),
              offstage: index != branch,
              child: TickerMode(
                enabled: index == branch,
                child: ExcludeFocus(
                  excluding: index != branch,
                  child: NavigatorPopHandler<Object?>(
                    enabled: index == branch,
                    onPopWithResult: (result) {
                      if (index != branch) return;
                      if (tab == 4 && calculation >= 0 && !active.canPop()) {
                        setState(() => calculation = -1);
                        return;
                      }
                      if (tab == 5 && !active.canPop()) {
                        setState(() => tab = previousTab);
                        return;
                      }
                      active.pop(result);
                    },
                    child: TabMotion(
                      animation: index == branch
                          ? entrance
                          : kAlwaysCompleteAnimation,
                      direction: direction,
                      child: Navigator(
                        key: navigators[index],
                        pages: [
                          MaterialPage<void>(
                            child: Builder(
                              builder: (context) =>
                                  frame(context, index.$1, index.$2),
                            ),
                          ),
                        ],
                        onDidRemovePage: (_) {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ListenableBuilder(
              listenable: appUpdate,
              builder: (context, _) {
                if (!appUpdate.isAvailable) return const SizedBox.shrink();
                return SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: Pad.page.copyWith(top: 0, bottom: 0),
                    child: UpdateAvailableButton(
                      key: const ValueKey('update-available-button'),
                      label: S.updateAvailable,
                      onTap: () => unawaited(appUpdate.openStore()),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    },
  );

  Widget frame(BuildContext context, int tab, int calculator) {
    if (tab == 5) {
      return PopScope(
        canPop: false,
        child: SettingsPage(settingsPanel(), navigation: menu()),
      );
    }
    final alerts = <Widget>[
      if (store.status == SyncState.conflict)
        textAction(
          onPressed: () => resolve(context, widget.sync!),
          title: S.sync[store.status.index],
          destructive: true,
        ),
    ];
    if (tab == 0) {
      final user = widget.sync?.user;
      final name = user?.displayName ?? user?.email ?? '';
      final photo = user?.photoURL;
      final book = store.book;
      final navigation = menu();
      final Widget home = HomeSearch(
        topSection: widget.account != null && user == null
            ? CloudInvite(
                () => openAccountOptions(
                  active.overlay!.context,
                  widget.account!,
                  register: true,
                ),
              )
            : user != null
            ? AvatarBar(
                AvatarButton(name: name, photo: photo, onPressed: openSettings),
                name: user.displayName ?? '',
              )
            : null,
        header: Balance(
          Report(book, DateTime.now(), currency),
          currency,
          cards: book.cards,
        ),
        alerts: alerts,
        book: book,
        carts: carts,
        menu: navigation,
        simulations: FinancingSimulationRepository(store.box, currency),
        openSimulation: openSimulation,
        openPeriod: (start, wholeMonth) => setState(() {
          date = start;
          pickFrom = pickTo = wholeMonth ? null : start;
          this.tab = 1;
        }),
        open: open,
        chooseCart: chooseCart,
        child: Home(
          book,
          open,
          currency: currency,
          onCategories: openExpenses,
          onComplete: (o) async {
            try {
              await store.write(
                (next) => next.pay(o, o.remaining, DateTime.now()),
              );
            } catch (_) {
              if (mounted) {
                message(context, S.error, status: MessageStatus.error);
              }
            }
          },
          create: create,
          footer: RecentShortcuts(
            carts: carts,
            box: store.box,
            currency: currency,
            openCart: chooseCart,
            openSimulation: openSimulation,
          ),
        ),
      );
      return Scaffold(
        bottomNavigationBar: navigation,
        body: TabMotion.enter(context, home),
      );
    }
    return PageFrame(
      header: switch (tab) {
        1 || 2 || 3 => const SizedBox.shrink(),
        4 when calculator < 0 => sectionHeader(S.tools),
        4 => Padding(
          padding: Pad.sheetHeader,
          child: Row(
            children: [
              closeAction(onPressed: () => setState(() => calculation = -1)),
              Expanded(child: Text(S.modes[calculator], style: Type.heading)),
              CalculatorCartButton(calculatorCart(calculator)),
              CalculatorHistoryButton(
                box: store.box,
                currency: currency,
                mode: calculator,
                onPressed: () =>
                    calculatorForm(calculator).currentState?.showHistory(),
              ),
            ],
          ),
        ),
        _ => const SizedBox.shrink(),
      },
      alerts: alerts,
      navigation: tab == 4 && calculator >= 0 ? null : menu(),
      scrollable: tab == 4,
      bleed: tab == 1 || tab == 2 || tab == 3,
      pageKey: ValueKey(tab),
      child: page(tab, calculator),
    );
  }
}

class _TabbedPage extends StatefulWidget {
  final String title;
  final List<String> labels;
  // Sem abas, a página mostra só o cabeçalho e o conteúdo.
  final bool tabs;
  final int index;
  final VoidCallback? create;
  final ValueChanged<int> onChanged;
  final IndexedWidgetBuilder builder;
  const _TabbedPage({
    required this.title,
    required this.labels,
    this.tabs = true,
    required this.index,
    this.create,
    required this.onChanged,
    required this.builder,
  });
  @override
  State<_TabbedPage> createState() => _TabbedPageState();
}

class _TabbedPageState extends State<_TabbedPage>
    with SingleTickerProviderStateMixin {
  // 1 = cabeçalho inteiro à mostra, 0 = escondido.
  late final reveal = AnimationController(
    vsync: this,
    value: 1,
    duration: Motion.slide,
  );
  bool revealing = false;

  @override
  void dispose() {
    reveal.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_TabbedPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      reveal.animateTo(1, curve: Curves.easeOutCubic);
    }
  }

  final entriesKey = GlobalKey();
  double entriesExtent = Dim.entriesHeader;

  // Mede a altura real do cabeçalho, que cresce com o texto ampliado.
  void measureEntries() {
    final height = entriesKey.currentContext?.size?.height;
    if (mounted && height != null && height != entriesExtent) {
      setState(() => entriesExtent = height);
    }
  }

  Widget entriesHeader() => Column(
    key: entriesKey,
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Dim.entriesHeader),
        child: Center(
          heightFactor: 1,
          child: Padding(
            padding: Pad.page,
            child: Row(
              children: [
                Expanded(child: Text(widget.title, style: Type.title)),
                if (widget.create != null)
                  captionAction(onPressed: widget.create, title: S.create),
              ],
            ),
          ),
        ),
      ),
      if (widget.tabs)
        FilterTabs(
          labels: widget.labels,
          index: widget.index,
          onChanged: (v) {
            widget.onChanged(v);
            reveal.value = 1;
          },
        ),
    ],
  );

  // Só a rolagem do usuário (dedo ou roda do mouse) mexe no cabeçalho; o
  // ajuste automático da lista, como ao subir o teclado, não conta.
  bool userScrolling = false;
  void markWheel(PointerSignalEvent event) {
    if (event is PointerScrollEvent) userScrolling = true;
  }

  // O cabeçalho acompanha o dedo: esconde ao descer a lista, volta ao subir
  // e, ao soltar, termina o movimento com animação.
  bool collapse(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollStartNotification && n.dragDetails != null) {
      userScrolling = true;
    }
    if (n is ScrollUpdateNotification && n.scrollDelta != null) {
      if (!userScrolling) return false;
      final delta = n.scrollDelta!;
      if (n.metrics.pixels <= 0) {
        reveal.value = 1;
      } else if (!n.metrics.outOfRange && delta != 0) {
        revealing = delta < 0;
        reveal.value = (reveal.value - delta / entriesExtent).clamp(0.0, 1.0);
      }
    } else if (n is ScrollEndNotification) {
      userScrolling = false;
      if (reveal.value % 1 != 0) {
        reveal.animateTo(revealing ? 1 : 0, curve: Curves.easeOutCubic);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => measureEntries());
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: collapse,
          child: Listener(
            onPointerSignal: markWheel,
            child: SwipePages(
              index: widget.index,
              count: widget.labels.length,
              topInset: entriesExtent,
              onChanged: widget.onChanged,
              builder: widget.builder,
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AnimatedBuilder(
            animation: reveal,
            builder: (context, child) => Opacity(
              opacity: reveal.value,
              child: Transform.translate(
                offset: Offset(0, -(1 - reveal.value) * entriesExtent),
                child: child,
              ),
            ),
            child: ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: entriesHeader(),
            ),
          ),
        ),
      ],
    );
  }
}
