import 'dart:async';
import 'dart:convert';
import 'dart:typed_data' show Float32List;
import 'dart:math' hide log;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'store.dart';

part 'focus.dart';
part 'experience.dart';
part 'glass.dart';
part 'water.dart';
part 'weather.dart';
part 'personal.dart';
part 'garden.dart';
part 'growth.dart';
part 'planner.dart';
part 'monthly.dart';
part 'rewards.dart';
part 'tasks.dart';
part 'insights.dart';
part 'options.dart';

const paper = Color(0xfff9edda),
    milk = Color(0xffffefd7),
    ink = Color(0xff101c17),
    blue = Color(0xff0b2032),
    pine = Color(0xff12382f),
    orange = Color(0xffce470c);

const ease = Curves.easeOutCubic;
Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  binding.deferFirstFrame();
  final store = Store();
  Scenery.warmUp();
  await store.load();
  runApp(Cadence(store));
}

class Cadence extends StatelessWidget {
  final Store store;
  const Cadence(this.store, {super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Cadence',
    theme: ThemeData(
      fontFamily: 'Lake',
      colorSchemeSeed: pine,
      scaffoldBackgroundColor: paper,
    ),
    home: Home(store),
  );
}

class Home extends StatefulWidget {
  final Store store;
  const Home(this.store, {super.key});
  @override
  State<Home> createState() => Lake();
}

class Lake extends State<Home> with WidgetsBindingObserver {
  Store get db => widget.store;
  D get cfg => db.settings;
  int weekOffset = 0, monthOffset = 0;
  String? outside;
  bool get deep =>
      zen &&
      db.focus &&
      cfg['deepFocus'] &&
      db.started != null &&
      outside != db.started;
  Future<void> leaveFocus() async {
    if (!deep) {
      go(0);
      return;
    }
    final id = db.started;
    if (await confirm(
          'Leave Deep Focus?',
          db.running
              ? 'Your timer will keep running.'
              : 'Your timer will stay paused.',
        ) &&
        mounted &&
        id == db.started) {
      outside = id;
      go(0);
    }
  }

  bool zen = false, ready = false, presented = false;
  Timer? _clock;
  final scenery = Scenery();
  final contact = ValueNotifier<Offset?>(null);
  DateTime nowLocal = DateTime.now();
  final _skyUpdates = ValueNotifier<int>(0);
  bool get automatic => cfg['dynamicTheme'] == true;
  double get phase => automatic
      ? skyTime(nowLocal)
      : cfg['theme'] == 'dark'
      ? 22
      : 13;
  Daylight? _lighting;
  Daylight get lighting {
    final hour = phase;
    if (_lighting?.hour != hour) _lighting = Daylight(hour);
    return _lighting!;
  }

  bool get night => lighting.dark;
  Duration get skyGlide => glide * 2.5;

  void syncSky() {
    _clock?.cancel();
    if (!mounted || !db.foreground) return;
    final next = DateTime.now();
    final changed =
        !DateUtils.isSameDay(next, nowLocal) ||
        ((automatic ||
                tab == 12 ||
                cfg['weather'] == 'auto' && next.hour != nowLocal.hour) &&
            skyTime(next) != skyTime(nowLocal));
    nowLocal = next;
    if (changed) {
      _skyUpdates.value++;
      setState(() {});
    }
    // Align to wall time rather than repeating from the app launch instant.
    final delay = 60000 - next.second * 1000 - next.millisecond;
    _clock = Timer(Duration(milliseconds: delay), syncSky);
  }

  Color get text => night ? milk : ink;
  Color get page => shadeSurface(
    automatic
        ? lighting.paper
        : night
        ? blue
        : paper,
  );
  Color get sheetColor => shadeSurface(
    automatic
        ? lighting.sheet
        : night
        ? const Color(0xff122a3c)
        : const Color(0xfffff6e7),
  );
  Color get accent => hueColor(cfg['hue']);
  Color get primary =>
      palette == 'classic' ? (night ? milk : pine) : paletteInk;
  Color get onPrimary => night ? blue : milk;
  Color get muted => night ? const Color(0xffbddbcf) : const Color(0xff204936);
  Color get edge => text.withValues(alpha: .22);
  Widget themedGlass(Widget child) => _GlassStyle(
    cfg['opacity'],
    economical,
    palette != 'classic'
        ? shadeSurface(lighting.glass, strength: .62)
        : automatic
        ? lighting.glass
        : null,
    child: child,
  );
  bool islandOpen = false;
  int tab = 0, days = 7, gardenOffset = 0;
  int? bar;
  double u = 1, w = 390, h = 800, nav = 68;
  bool expanded = true, reports = false;
  String statsProject = '',
      query = '',
      filter = '',
      priority = '',
      calFilter = '';
  DateTime date = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    db.addListener(refresh);
    db.alert = message;
    db.wallClockChanged = syncSky;
    syncSky();
    db.reflect = (s) => WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) reflection(s);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!ready) {
      ready = true;
      scenery.load(db.scene).whenComplete(() {
        if (!mounted) return;
        refresh();
        db.listen();
        final binding = WidgetsBinding.instance;
        binding.allowFirstFrame();
        // Animate the already visible dial once. There is no Flutter splash route.
        binding.waitUntilFirstFrameRasterized.then((_) {
          if (mounted) setState(() => presented = true);
        });
        if (db.warning != null)
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) message(db.warning!);
          });
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    db.foreground = state == AppLifecycleState.resumed;
    db.schedulePulse();
    syncSky();
    if (mounted) setState(() {});
    if (db.foreground) {
      db.deviceInfo();
      db.readClock().then((_) {
        if (mounted) db.tick();
      });
    }
    db.audio();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    db.alert = null;
    db.wallClockChanged = null;
    _skyUpdates.dispose();
    contact.dispose();
    _clock?.cancel();
    scenery.dispose();
    db.removeListener(refresh);

    db.dispose();
    super.dispose();
  }

  void refresh() {
    if (!mounted) return;
    if (db.focus && db.running && cfg['deepFocus'] && db.started != outside) {
      tab = 0;
      zen = true;
    }
    if (!showIsland) islandOpen = false;
    final scene = db.scene;
    if (scenery.requested != scene) {
      scenery.select(scene).then((_) {
        if (mounted) setState(() {});
      });
    }
    setState(() {});
  }

  void go(int i) {
    db.haptic();
    setState(() {
      if (i == 13) monthOffset = 0;
      if (i == 11) weekOffset = 0;
      if (i == 8) gardenOffset = 0;
      islandOpen = false;
      tab = i;
      zen = false;
    });
  }

  void message(String s) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(s), duration: const Duration(seconds: 4)),
      );
  }

  TextStyle style(
    double size, {
    int weight = 500,
    bool serif = false,
    Color? color,
  }) => TextStyle(
    fontFamily: serif ? 'LakeSerif' : 'Lake',
    fontSize: size * u,
    color: color ?? text,
    fontVariations: [
      ui.FontVariation('wght', weight.toDouble()),
      if (serif) const ui.FontVariation('opsz', 24),
    ],
    fontWeight: FontWeight.values[(weight ~/ 100 - 1).clamp(0, 8)],
    height: 1.18,
    letterSpacing: -size * u * (serif ? .045 : .016),
  );
  Widget t(
    String value, {
    double size = 18,
    int weight = 500,
    bool serif = false,
    Color? color,
    int? lines = 1,
    TextAlign? align,
  }) => Text(
    value,
    style: style(size, weight: weight, serif: serif, color: color),
    maxLines: lines,
    textAlign: align,
    overflow: lines == null ? TextOverflow.visible : TextOverflow.ellipsis,
  );
  Widget heading(String s) => t(s, serif: true, size: 25, weight: 680);
  Widget gap(double x) => SizedBox(width: x * u, height: x * u);
  Widget line() => Divider(color: edge, height: 1, thickness: 1);
  Widget tap(Widget child, VoidCallback? fn, {String? label}) => Semantics(
    button: true,
    label: label,
    enabled: fn != null,
    child: InkWell(
      onTap: fn,
      borderRadius: BorderRadius.circular(12),
      child: child,
    ),
  );
  Widget icon(
    IconData symbol,
    VoidCallback? fn,
    String label, {
    double size = 27,
  }) => IconButton(
    tooltip: label,
    onPressed: fn,
    icon: Icon(symbol, size: size * u, color: fn == null ? edge : text),
  );
  Widget inset(Widget child) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 24 * u),
    child: child,
  );
  Widget pill(String name, VoidCallback? fn, {IconData? symbol}) => SizedBox(
    width: double.infinity,
    height: max(46, 56 * u),
    child: jewel(
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (symbol != null) ...[
            Icon(symbol, size: 24 * u, color: onPrimary),
            gap(7),
          ],
          Flexible(child: t(name, size: 21, weight: 710, color: onPrimary)),
        ],
      ),
      fn,
    ),
  );
  Widget row(
    String name,
    IconData symbol,
    VoidCallback? fn, {
    String? value,
    Widget? end,
    Color? color,
    String? detail,
  }) => tap(
    ConstrainedBox(
      constraints: BoxConstraints(minHeight: max(44, 49 * u)),
      child: Row(
        children: [
          Icon(symbol, color: color ?? text, size: 26 * u),
          gap(13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                t(name, color: color, size: 19),
                if (detail != null)
                  t(detail, size: 15, color: text.withValues(alpha: .74)),
              ],
            ),
          ),
          if (value != null) t(value),
          if (end != null)
            end
          else if (fn != null)
            Icon(Icons.chevron_right, size: 23 * u, color: text),
        ],
      ),
    ),
    fn,
  );
  Widget top(String name, List<Widget> actions) => inset(
    SizedBox(
      height: 68 * u,
      child: Row(
        children: [
          SunLogo(34 * u, accent),
          gap(12),
          Expanded(child: t(name, size: 40, weight: 660, serif: true)),
          for (final action in actions) ...[gap(7), lens(action)],
        ],
      ),
    ),
  );
  Widget dot(Color c, [double size = 11]) => Container(
    width: size * u,
    height: size * u,
    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
  );
  Widget art(String name, double height) => SizedBox(
    width: w,
    height: height,
    child: night
        ? ShaderMask(
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.white,
                Colors.white,
                Colors.transparent,
              ],
              stops: [0, .15, .84, 1],
            ).createShader(r),
            blendMode: BlendMode.dstIn,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.centerRight,
                    maxWidth: w * 2.004,
                    minWidth: w * 2.004,
                    maxHeight: height * (name == 'peaks' ? 4.5 : 1.55),
                    minHeight: height * (name == 'peaks' ? 4.5 : 1.55),
                    child: Image.asset('assets/lake.webp', fit: BoxFit.fill),
                  ),
                ),
                if (name != 'peaks')
                  Positioned(
                    left: w * .70,
                    top: height * .70,
                    child: CustomPaint(
                      size: Size(w * .14, w * .051),
                      painter: Boat(),
                    ),
                  ),
              ],
            ),
          )
        : ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.white,
                Colors.white,
                Colors.transparent,
              ],
              stops: [0, .12, .86, 1],
            ).createShader(bounds),
            child: Image.asset('assets/$name.webp', fit: BoxFit.fill),
          ),
  );
  Widget book(List<Widget> children) => SingleChildScrollView(
    key: ValueKey(tab),
    padding: EdgeInsets.only(bottom: nav),
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: h - nav),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
  Widget navBar() => SizedBox(
    height: nav,
    child: Padding(
      padding: EdgeInsets.fromLTRB(14 * u, 6 * u, 14 * u, 10 * u),
      child: rail(
        4,
        min(tab, 3),
        Row(
          children: [
            for (final (i, label, icon) in [
              (0, 'Focus', Icons.timer_outlined),
              (1, 'Tasks', Icons.check_circle_outline_rounded),
              (2, 'Stats', Icons.bar_chart_rounded),
              (3, 'More', Icons.more_horiz_rounded),
            ])
              Expanded(
                child: Semantics(
                  selected: min(tab, 3) == i,
                  child: Press(
                    tap(
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              icon,
                              size: 26 * u,
                              color: min(tab, 3) == i ? accent : text,
                            ),
                            t(
                              label,
                              size: 14,
                              weight: min(tab, 3) == i ? 750 : 560,
                              color: min(tab, 3) == i ? accent : text,
                            ),
                          ],
                        ),
                      ),
                      () => i == 3 ? more() : go(i),
                    ),
                  ),
                ),
              ),
          ],
        ),
        dock: true,
        change: (i) => i == 3 ? more() : go(i),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final brightness = night ? Brightness.light : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: page,
        systemNavigationBarColor: page,
        statusBarIconBrightness: brightness,
        systemNavigationBarIconBrightness: brightness,
      ),
      child: themedGlass(
        PopScope(
          canPop: tab == 0 && !zen,
          onPopInvokedWithResult: (popped, _) {
            if (!popped && islandOpen && showIsland) {
              expandIsland(false);
              return;
            }
            if (!popped) leaveFocus();
          },
          child: Scaffold(
            backgroundColor: page,
            resizeToAvoidBottomInset: false,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, box) {
                  h = box.maxHeight;
                  w = min(box.maxWidth, max(360, min(530, h * .68)));
                  u = min(w / 420, max(.82, h / 806)).clamp(.76, 1.23);
                  nav = max(68, 84 * u);
                  return Center(
                    child: SizedBox(
                      width: w,
                      height: h,
                      child: AnimatedContainer(
                        duration: skyGlide,
                        curve: ease,
                        decoration: BoxDecoration(
                          gradient: tab == 0
                              ? LinearGradient(colors: [page, page, page])
                              : LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: palette != 'classic'
                                      ? lighting.backdrop
                                            .map(
                                              (c) => shadeSurface(
                                                c,
                                                strength: .48,
                                              ),
                                            )
                                            .toList()
                                      : automatic
                                      ? lighting.backdrop
                                      : night
                                      ? const [
                                          Color(0xff24465a),
                                          blue,
                                          Color(0xff183950),
                                        ]
                                      : const [
                                          Color(0xffffead6),
                                          Color(0xfffff6e6),
                                          Color(0xffc4dfd9),
                                        ],
                                ),
                        ),
                        child: Material(
                          type: MaterialType.transparency,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                top: showIsland ? 52 * u : 0,
                                child: AnimatedContainer(
                                  duration: glide,
                                  curve: ease,
                                  transform: Matrix4.translationValues(
                                    0,
                                    showIsland && islandOpen ? 65 * u : 0,
                                    0,
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: glide,
                                    reverseDuration: glide * 0.65,
                                    switchInCurve: ease,
                                    switchOutCurve: Curves.easeOutCubic,
                                    transitionBuilder: pageTransition,
                                    child: KeyedSubtree(
                                      key: ValueKey(tab),
                                      child: switch (tab) {
                                        0 => focusPage(),
                                        1 => Padding(
                                          padding: EdgeInsets.only(bottom: nav),
                                          child: taskPage(),
                                        ),
                                        2 => analytics(),
                                        3 => calendar(),
                                        4 => preferences(),
                                        5 => projects(),
                                        6 => history(),
                                        8 => garden(),
                                        9 => personalise(),
                                        10 => goals(),
                                        11 => weekly(),
                                        12 => planner(),
                                        13 => monthly(),
                                        14 => guardPage(),
                                        _ => achievements(),
                                      },
                                    ),
                                  ),
                                ),
                              ),
                              if (tab > 1)
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  height: nav + 12 * u,
                                  child: IgnorePointer(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            page.withAlpha(0),
                                            page.withValues(alpha: .65),
                                            automatic || palette != 'classic'
                                                ? shadeSurface(
                                                    lighting.backdrop.last,
                                                    strength: .48,
                                                  )
                                                : night
                                                ? const Color(0xff19394e)
                                                : const Color(0xffd1e5de),
                                          ],
                                          stops: const [0, .24, .74],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              AnimatedPositioned(
                                duration: glide,
                                curve: ease,
                                left: 0,
                                right: 0,
                                bottom: zen ? -nav : 0,
                                child: navBar(),
                              ),
                              if (showIsland && islandOpen)
                                Positioned.fill(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => expandIsland(false),
                                  ),
                                ),
                              if (showIsland) island(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<T?> sheet<T>(
    String title,
    Widget Function(BuildContext ctx, StateSetter update) content,
  ) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      barrierColor: const Color(0x51041822),
      sheetAnimationStyle: AnimationStyle(
        duration: glide,
        reverseDuration: glide * .75,
      ),
      builder: (c) => ValueListenableBuilder<int>(
        valueListenable: _skyUpdates,
        builder: (_, tick, child) => themedGlass(
          Theme(
            data: ThemeData(
              useMaterial3: true,
              fontFamily: 'Lake',
              colorScheme: ColorScheme.fromSeed(
                seedColor: pine,
                brightness: night ? Brightness.dark : Brightness.light,
              ),
            ),
            child: StatefulBuilder(
              builder: (ctx, update) => Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(ctx).bottom,
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.all(8 * u),
                    child: Glass(
                      SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(20 * u, 9, 20 * u, 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: 38,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: edge,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                            ),
                            gap(5),
                            Row(
                              children: [
                                Expanded(child: heading(title)),
                                lens(
                                  icon(
                                    Icons.close_rounded,
                                    () => Navigator.pop(ctx),
                                    'Close',
                                    size: 22,
                                  ),
                                ),
                              ],
                            ),
                            gap(12),
                            content(ctx, update),
                          ],
                        ),
                      ),
                      dark: night,
                      blur: 14,
                      radius: 32 * u,
                      tint: sheetColor.withValues(alpha: .88),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> confirm(String label, String body) async =>
      await sheet<bool>(
        label,
        (ctx, _) => Column(
          children: [
            t(body, lines: null),
            gap(20),
            pill('Confirm', () => Navigator.pop(ctx, true)),
          ],
        ),
      ) ??
      false;
  Widget field(
    String label,
    void Function(String) onChange, {
    String initial = '',
    int lines = 1,
    bool number = false,
    bool autofocus = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: TextFormField(
      initialValue: initial,
      autofocus: autofocus,
      maxLines: lines,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      onChanged: onChange,
      style: style(18),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: style(16, color: text.withValues(alpha: .78)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
      ),
    ),
  );
  Widget select(
    String label,
    String value,
    Map<String, String> items,
    ValueChanged<String> onChanged,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: items.containsKey(value) ? value : null,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: style(16, color: text.withValues(alpha: .78)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
      ),
      items: [
        for (final e in items.entries)
          DropdownMenuItem(
            value: e.key,
            child: Text(e.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    ),
  );
  Map<String, String> get projectNames => {
    'general': 'General',
    for (final p in db.projects) p['id']: p['name'],
  };
  Map<String, String> writableProjects([String? keep]) => {
    'general': 'General',
    for (final p in db.projects)
      if (!p['archived'] || p['id'] == keep) p['id']: p['name'],
  };
  void more({bool quick = false}) {
    int? expandedGroup;
    sheet(quick ? 'Quick commands' : 'More', (ctx, update) {
      VoidCallback action(VoidCallback task) => () {
        Navigator.pop(ctx);
        task();
      };
      Widget destination(int id, String label, IconData symbol) =>
          row(label, symbol, action(() => go(id)));
      Widget logEntry() => row(
        'Log a session',
        Icons.add_circle_outline,
        action(() => logSession(DateTime.now())),
      );
      Widget modes() =>
          row('Timer modes & presets', Icons.tune, action(presets));
      if (quick) {
        return Column(
          children: [
            row(
              db.running ? 'Pause' : 'Start',
              db.running ? Icons.pause : Icons.play_arrow,
              action(() {
                go(0);
                db.toggle();
              }),
            ),
            row('Reset timer', Icons.refresh, action(() => db.reset(db.mode))),
            line(),
            modes(),
            logEntry(),
            destination(12, 'Smart Focus Planner', Icons.event_note_rounded),
          ],
        );
      }
      Widget shortcut(int id, String label, IconData symbol) => Expanded(
        child: tap(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Container(
                  height: 46,
                  width: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: text.withValues(alpha: .065),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .38),
                    ),
                  ),
                  child: Icon(symbol, color: text, size: 24),
                ),
                gap(6),
                t(label, size: 16, weight: 650),
              ],
            ),
          ),
          action(() => go(id)),
        ),
      );
      Widget group(
        int index,
        String label,
        IconData symbol,
        List<Widget> Function() items,
      ) {
        final opened = expandedGroup == index;
        return Column(
          children: [
            line(),
            Semantics(
              expanded: opened,
              child: row(
                label,
                symbol,
                () {
                  db.haptic();
                  update(() => expandedGroup = opened ? null : index);
                },
                end: AnimatedRotation(
                  turns: opened ? 0.5 : 0,
                  duration: glide,
                  curve: ease,
                  child: Icon(Icons.keyboard_arrow_down_rounded, color: muted),
                ),
              ),
            ),
            AnimatedSize(
              duration: glide,
              curve: ease,
              alignment: Alignment.topCenter,
              child: opened
                  ? Padding(
                      padding: EdgeInsets.only(left: 20 * u, bottom: 8),
                      child: Column(children: items()),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        );
      }

      return Column(
        children: [
          Row(
            children: [
              shortcut(5, 'Projects', Icons.folder_outlined),
              shortcut(3, 'Calendar', Icons.calendar_month_outlined),
              shortcut(6, 'History', Icons.history),
            ],
          ),
          gap(12),
          group(
            0,
            'Focus tools',
            Icons.timer_outlined,
            () => [
              destination(12, 'Smart Focus Planner', Icons.event_note_rounded),
              logEntry(),
              modes(),
              row(
                'Quick commands',
                Icons.bolt_outlined,
                action(() => more(quick: true)),
              ),
            ],
          ),
          group(
            1,
            'Reports',
            Icons.insights_rounded,
            () => [
              destination(11, 'Weekly report', Icons.view_week_outlined),
              destination(13, 'Monthly insights', Icons.auto_graph_rounded),
            ],
          ),
          group(
            2,
            'Garden & rewards',
            Icons.local_florist_outlined,
            () => [
              destination(8, 'Focus Garden', Icons.local_florist_outlined),
              destination(
                10,
                'Goals & rewards',
                Icons.workspace_premium_outlined,
              ),
              destination(7, 'Achievements', Icons.emoji_events_outlined),
            ],
          ),
          group(
            3,
            'Settings & appearance',
            Icons.settings_outlined,
            () => [
              destination(4, 'Settings', Icons.settings_outlined),
              destination(9, 'Personalize', Icons.palette_outlined),
              row(
                night ? 'Day mode' : 'Night mode',
                night ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                action(() {
                  cfg['theme'] = night ? 'light' : 'dark';
                  cfg['dynamicTheme'] = false;
                  db.changed();
                }),
              ),
            ],
          ),
        ],
      );
    });
  }
}

class SunLogo extends StatelessWidget {
  final double size;
  final Color color;
  const SunLogo(this.size, this.color, {super.key});
  @override
  Widget build(BuildContext context) => ClipOval(
    child: SizedBox.square(
      dimension: size,
      child: Column(
        children: [
          for (final i in [62, 4, 8, 4, 8, 4, 10].asMap().entries)
            Expanded(
              flex: i.value,
              child: Container(color: i.key.isEven ? color : null),
            ),
        ],
      ),
    ),
  );
}
