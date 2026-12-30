part of 'main.dart';

const weatherNames = {
  'auto': 'Auto',
  'clear': 'Clear',
  'clouds': 'Clouds',
  'rain': 'Rain',
  'snow': 'Snow',
  'fog': 'Fog',
  'storm': 'Storm',
};
const qualityNames = {'auto': 'Auto', 'full': 'Full', 'save': 'Saver'};

extension Experience on Lake {
  bool get economical =>
      cfg['quality'] == 'save' || (cfg['quality'] == 'auto' && db.saver);
  bool get showIsland =>
      tab != 0 && cfg['island'] && db.started != null && !zen;
  String get weather {
    if (cfg['weather'] != 'auto') return cfg['weather'];
    if (db.scene == 'space') return 'clear';
    if (db.scene == 'snow' || db.scene == 'aurora') return 'snow';
    final slot =
        (nowLocal.hour ~/ 3 +
            nowLocal.day +
            nowLocal.month +
            scenes.keys.toList().indexOf(db.scene)) %
        8;
    if (nowLocal.hour >= 5 && nowLocal.hour < 8) return 'fog';
    return const [
      'rain',
      'clouds',
      'clear',
      'fog',
      'clouds',
      'rain',
      'clear',
      'clouds',
    ][slot];
  }

  void weatherMenu() => sheet(
    'Weather',
    (ctx, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        t(
          'Offline simulation. Auto varies by wallpaper and local time. Storm includes soft lightning. Turn off Living wallpaper for a still scene.',
          size: 15,
          color: muted,
          lines: null,
        ),
        gap(10),
        for (final e in weatherNames.entries)
          row(
            e.key == 'auto' && cfg['weather'] == 'auto'
                ? 'Auto · ${weatherNames[weather]}'
                : e.value,
            const {
              'auto': Icons.auto_awesome_rounded,
              'clear': Icons.wb_sunny_outlined,
              'clouds': Icons.cloud_outlined,
              'rain': Icons.water_drop_outlined,
              'snow': Icons.ac_unit,
              'fog': Icons.foggy,
              'storm': Icons.thunderstorm_outlined,
            }[e.key]!,
            () {
              cfg['weather'] = e.key;
              db.haptic();
              db.changed();
              Navigator.pop(ctx);
            },
            end: Icon(
              cfg['weather'] == e.key
                  ? Icons.check_circle_rounded
                  : Icons.circle_outlined,
              color: cfg['weather'] == e.key ? accent : edge,
            ),
          ),
      ],
    ),
  );
  void performanceMenu() => sheet(
    'Performance',
    (ctx, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (key, label, detail) in [
          ('auto', 'Auto', 'Adapts to frame times and Android Battery Saver.'),
          ('full', 'Full effects', 'Full particle detail and glass blur.'),
          (
            'save',
            'Battery Saver',
            'Lightweight glass, fewer particles and slower scenery updates.',
          ),
        ])
          tap(
            Padding(
              padding: EdgeInsets.symmetric(vertical: 13 * u),
              child: Row(
                children: [
                  Icon(
                    cfg['quality'] == key
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: cfg['quality'] == key ? accent : edge,
                  ),
                  gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        t(label, weight: 730),
                        gap(3),
                        t(detail, size: 15, color: muted, lines: null),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            () {
              cfg['quality'] = key;
              db.haptic();
              db.changed();
              Navigator.pop(ctx);
            },
          ),
        gap(10),
        t(
          'The timer follows the phone clock in every mode.',
          size: 14,
          color: muted,
          lines: null,
        ),
      ],
    ),
  );

  String get guardLabel => !db.guardEnabled
      ? 'Off'
      : !db.guardAvailable
      ? 'Needs Android access'
      : 'On · ${db.guarded.length} selected';
  Future<void> pickApps() async {
    final picked = db.guarded.toSet();
    try {
      final apps = await bridge.invokeMapMethod<String, String>('guardApps');
      if (!mounted || apps == null) return;
      final entries = apps.entries.toList()
        ..sort(
          (a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()),
        );
      String match = '';
      await sheet('Choose apps', (ctx, update) {
        final list = entries
            .where(
              (e) =>
                  e.value.toLowerCase().contains(match) ||
                  e.key.contains(match),
            )
            .toList();
        return Column(
          children: [
            field(
              'Search apps',
              (v) => update(() => match = v.toLowerCase().trim()),
            ),
            SizedBox(
              height: min(340 * u, h * .41),
              child: list.isEmpty
                  ? Center(child: t('No matching apps'))
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final e = list[i];
                        return row(
                          e.value,
                          picked.contains(e.key)
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          () => update(() {
                            if (!picked.add(e.key)) picked.remove(e.key);
                          }),
                          detail: e.key,
                          end: const SizedBox.shrink(),
                          color: picked.contains(e.key) ? accent : text,
                        );
                      },
                    ),
            ),
            gap(8),
            pill('Save selection · ${picked.length}', () {
              db.guard(db.guardEnabled, picked.toList());
              Navigator.pop(ctx);
            }),
          ],
        );
      });
    } on PlatformException {
      if (mounted) message('Android could not list apps.');
    }
  }

  Widget guardPage() => book([
    top('Strict Focus', [
      icon(Icons.refresh_rounded, db.deviceInfo, 'Refresh access'),
    ]),
    block(guardLabel, [
      t(
        'While a focus session runs, opening a selected app sends you to your Home screen. Pause the timer or take a break to use it again.',
        lines: null,
        size: 16,
      ),
      gap(12),
      row(
        'Choose apps',
        Icons.apps_rounded,
        pickApps,
        value: '${db.guarded.length}',
      ),
      line(),
      row(
        'Strict Focus',
        Icons.shield_outlined,
        db.guarded.isEmpty
            ? pickApps
            : () => db.guard(!db.guardEnabled, db.guarded),
        end: Switch(
          value: db.guardEnabled,
          activeTrackColor: night ? orange : pine,
          onChanged: db.guarded.isEmpty ? null : (v) => db.guard(v, db.guarded),
        ),
      ),
      if (db.guarded.isEmpty)
        t(
          'Choose at least one app first.',
          size: 15,
          color: muted,
          lines: null,
        ),
    ]),
    block('Android access', [
      t(
        'Cadence uses Accessibility to detect when a selected app opens and return you to Home. It does not read screen contents, record app usage or send data anywhere.',
        size: 16,
        lines: null,
      ),
      gap(12),
      t(
        'In Accessibility, open Cadence Strict Focus. You can revoke access there at any time.',
        size: 15,
        lines: null,
        color: muted,
      ),
      gap(12),
      pill(
        db.guardAvailable ? 'Manage access' : 'Open Accessibility',
        () async {
          try {
            await bridge.invokeMethod('guardSettings');
          } on PlatformException {
            if (mounted) message('Open Accessibility in Android settings.');
          }
        },
        symbol: Icons.accessibility_new_rounded,
      ),
    ]),
    if (db.guarded.isNotEmpty)
      block('Selected apps', [
        for (final app in db.guarded)
          row(
            app,
            Icons.remove_circle_outline,
            () => db.guard(
              db.guardEnabled,
              db.guarded.where((v) => v != app).toList(),
            ),
            end: const SizedBox.shrink(),
          ),
      ]),
    inset(row('Settings', Icons.settings_outlined, () => go(4))),
  ]);

  void expandIsland(bool open) {
    if (islandOpen == open) return;
    db.haptic();
    islandOpen = open;
    refresh();
  }

  Widget island() {
    final reduced = glide == Duration.zero;
    return Positioned(
      top: 4 * u,
      left: 0,
      right: 0,
      child: Center(
        child: RepaintBoundary(
          child: GestureDetector(
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0).abs() > 40)
                expandIsland(d.primaryVelocity! > 0);
            },
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: islandOpen ? 1 : 0),
              duration: glide,
              curve: reduced ? Curves.linear : Curves.easeOutBack,
              builder: (context, v, child) {
                final k = v.clamp(0.0, 1.0);
                return SizedBox(
                  width: min(w - 24 * u, (164 + 177 * v) * u),
                  height: (44 + 65 * v) * u,
                  child: Glass(
                    ClipRect(
                      child: Stack(
                        children: [
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: 44 * u,
                            child: tap(
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    db.running
                                        ? (db.focus
                                              ? Icons.timer_outlined
                                              : Icons.coffee_rounded)
                                        : Icons.pause_rounded,
                                    size: 21 * u,
                                    color: const Color(0xffffbc83),
                                  ),
                                  gap(9),
                                  ListenableBuilder(
                                    listenable: db.seconds,
                                    builder: (_, child) => Text(
                                      clock(
                                        db.flow ? db.elapsed : db.remaining,
                                      ),
                                      style: style(21, weight: 730, color: milk)
                                          .copyWith(
                                            fontFeatures: const [
                                              ui.FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ),
                                  gap(9),
                                  Transform.rotate(
                                    angle: k * pi,
                                    child: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: milk,
                                      size: 21 * u,
                                    ),
                                  ),
                                ],
                              ),
                              () => expandIsland(!islandOpen),
                              label: islandOpen
                                  ? 'Collapse timer'
                                  : 'Expand timer',
                            ),
                          ),
                          if (k > .36)
                            Positioned(
                              top: 43 * u,
                              left: 12 * u,
                              right: 12 * u,
                              height: 55 * u,
                              child: Opacity(
                                opacity: ((k - .36) / .64).clamp(0, 1),
                                child: Row(
                                  children: [
                                    gap(6),
                                    Expanded(
                                      child: tap(
                                        Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            t(
                                              db.focus
                                                  ? (db.task?['title'] ??
                                                        modes[db.mode]!)
                                                  : modes[db.mode]!,
                                              size: 17,
                                              color: milk,
                                              weight: 710,
                                            ),
                                            t(
                                              'Open timer',
                                              size: 14,
                                              color: const Color(0xffb6d8ce),
                                            ),
                                          ],
                                        ),
                                        () => go(0),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: db.running ? 'Pause' : 'Resume',
                                      onPressed: () {
                                        db.haptic(firm: true);
                                        db.toggle();
                                      },
                                      icon: Icon(
                                        db.running
                                            ? Icons.pause_circle_rounded
                                            : Icons.play_circle_fill_rounded,
                                        color: milk,
                                        size: 34 * u,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Open timer',
                                      onPressed: () => go(0),
                                      icon: Icon(
                                        Icons.open_in_full_rounded,
                                        color: milk,
                                        size: 21 * u,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    dark: true,
                    tint: const Color(0xf5111c26),
                    radius: 26 * u,
                    blur: 6,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
