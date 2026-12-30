part of 'main.dart';

class _GlassStyle extends InheritedTheme {
  final double density;
  final bool light;
  final Color? tint;
  const _GlassStyle(
    this.density,
    this.light,
    this.tint, {
    required super.child,
  });
  @override
  Widget wrap(BuildContext context, Widget child) =>
      _GlassStyle(density, light, tint, child: child);
  @override
  bool updateShouldNotify(_GlassStyle oldWidget) =>
      oldWidget.light != light ||
      oldWidget.density != density ||
      oldWidget.tint != tint;
}

const _sceneInfo = {
  'aurora': (Icons.nights_stay_outlined, 'Aurora over snow peaks', 0xff287d7c),
  'lantern': (
    Icons.wb_twilight_rounded,
    'Floating lights and fireflies',
    0xffb44b28,
  ),
  'lake': (
    Icons.sailing_outlined,
    'Drifting boat and reflected sunlight',
    0xff237983,
  ),
  'garden': (
    Icons.local_florist_outlined,
    'Cherry blossom, koi and a temple',
    0xffbd5674,
  ),
  'snow': (
    Icons.landscape_outlined,
    'Drifting snow and alpine pines',
    0xff587fa6,
  ),
  'ocean': (Icons.waves_rounded, 'Coastal light and rolling waves', 0xff067f91),
  'space': (
    Icons.public_rounded,
    'Ringed planet and shooting stars',
    0xff7655b4,
  ),
};
const _channels = {
  'softRain': ('Rain', Icons.water_drop_outlined),
  'fire': ('Fireplace', Icons.local_fire_department_outlined),
  'ocean': ('Ocean', Icons.waves_rounded),
  'forest': ('Forest', Icons.forest_outlined),
  'thunder': ('Thunder', Icons.thunderstorm_outlined),
  'brownNoise': ('Brown noise', Icons.graphic_eq_rounded),
  'binaural': ('Binaural', Icons.headphones_rounded),
  'tickVolume': ('Tick', Icons.timer_outlined),
};

extension Personal on Lake {
  Color hueColor(double value) {
    if (value < 0 && palette != 'classic') return paletteInk;
    if (value < 0) return night ? const Color(0xffff8c43) : orange;
    // Adjust luminance so both pale glass and dark glass retain contrast.
    var c = HSLColor.fromAHSL(1, value, .78, night ? .72 : .41);
    for (int i = 0; i < 13; i++) {
      final luminance = c.toColor().computeLuminance();
      if (night ? luminance > .43 : luminance < .17) break;
      c = c.withLightness((c.lightness + (night ? .02 : -.02)).clamp(.10, .92));
    }
    return c.toColor();
  }

  Widget dayGuide() => Padding(
    padding: EdgeInsets.only(top: 4 * u, bottom: 10 * u),
    child: Row(
      children: [
        for (final (label, start, icon, color) in [
          ('Morning', '06:00', Icons.wb_twilight_rounded, 0xffffcb7f),
          ('Afternoon', '12:00', Icons.wb_sunny_outlined, 0xffa5e3ff),
          ('Sunset', '17:00', Icons.wb_twilight, 0xffff936e),
          ('Night', '19:00', Icons.nights_stay_outlined, 0xff294771),
        ])
          Expanded(
            child: Column(
              children: [
                AnimatedContainer(
                  duration: skyGlide,
                  width: 35 * u,
                  height: 35 * u,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(color),
                    border: Border.all(
                      color: lighting.name == label ? text : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 20 * u,
                    color: label == 'Night' ? milk : ink,
                  ),
                ),
                gap(4),
                FittedBox(
                  child: t(
                    label,
                    size: 14,
                    weight: lighting.name == label ? 760 : 520,
                  ),
                ),
                t(start, size: 13, color: muted),
              ],
            ),
          ),
      ],
    ),
  );

  Widget personalise() {
    final selected = db.scene;
    final hue = cfg['hue'] as double;
    final density = cfg['opacity'] as double;
    void choose(String key, dynamic value) {
      if (cfg[key] == value) return;
      cfg[key] = value;
      db.haptic();
      db.changed();
    }

    Widget group(String name, List<Widget> items) => panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [gap(4), heading(name), gap(10), ...items, gap(4)],
      ),
    );
    return book([
      top('Personalize', [
        icon(Icons.check_rounded, () => go(0), 'Return to focus'),
      ]),
      group('Wallpaper', [
        for (final e in scenes.entries)
          Builder(
            builder: (_) {
              final (symbol, detail, hex) = _sceneInfo[e.key]!;
              final chosen = e.key == selected;
              final threshold = unlocks[e.key] ?? 0;
              final locked = threshold > db.progress.xp;
              return Semantics(
                selected: chosen,
                child: tap(
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 8 * u),
                    child: Row(
                      children: [
                        Glass(
                          SizedBox.square(
                            dimension: 45 * u,
                            child: Icon(
                              symbol,
                              color: Colors.white,
                              size: 25 * u,
                            ),
                          ),
                          dark: true,
                          radius: 15 * u,
                          tint: Color(hex),
                          lift: .38,
                        ),
                        gap(13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              t(e.value, weight: chosen ? 750 : 590),
                              t(
                                locked ? 'Unlock at $threshold XP' : detail,
                                size: 13,
                                color: muted,
                                lines: 2,
                              ),
                            ],
                          ),
                        ),
                        gap(6),
                        Icon(
                          locked
                              ? Icons.lock_outline
                              : chosen
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked,
                          color: chosen ? accent : edge,
                          size: 24 * u,
                        ),
                      ],
                    ),
                  ),
                  () => locked ? go(10) : choose('scene', e.key),
                ),
              );
            },
          ),
        line(),
        row(
          'Soundscape',
          Icons.surround_sound_rounded,
          audio,
          detail: db.follow ? 'Following ${scenes[selected]}' : 'Manual mix',
        ),
        row(
          'Weather',
          Icons.cloud_outlined,
          weatherMenu,
          value: weatherNames[cfg['weather']],
        ),
        toggle('livingLake', 'Living wallpaper', Icons.animation_rounded),
        toggle('dynamicTheme', 'Dynamic theme', Icons.schedule_rounded),
        if (automatic) dayGuide(),
      ]),
      rewardThemes(),
      group('Timer style', [
        segments(
          dialOptions.values.toList(),
          dialOptions.keys.toList().indexOf(cfg['dial']),
          (i) => choose('dial', dialOptions.keys.elementAt(i)),
        ),
      ]),
      group('Accent colour', [
        Row(
          children: [
            for (final v in [-1.0, 345.0, 282.0, 223.0, 183.0, 146.0, 45.0])
              Expanded(
                child: Semantics(
                  label: v < 0 ? 'Theme accent' : 'Hue ${v.round()}',
                  selected: hue == v,
                  child: tap(
                    Center(
                      child: Container(
                        width: 36 * u,
                        height: 36 * u,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: hueColor(v),
                          border: Border.all(color: Colors.white54, width: 1.5),
                        ),
                        child: hue == v
                            ? Icon(
                                Icons.check_rounded,
                                color: page,
                                size: 22 * u,
                              )
                            : null,
                      ),
                    ),
                    () => choose('hue', v),
                  ),
                ),
              ),
          ],
        ),
        gap(9),
        Row(
          children: [
            t('Hue', size: 16),
            Expanded(
              child: Slider(
                value: hue < 0 ? 19 : hue,
                min: 0,
                max: 359,
                activeColor: accent,
                inactiveColor: edge,
                onChanged: (v) {
                  cfg['hue'] = v;
                  refresh();
                },
                onChangeEnd: (_) => db.changed(),
              ),
            ),
            SizedBox(
              width: 48 * u,
              child: t(
                hue < 0 ? 'Auto' : '${hue.round()}°',
                size: 15,
                align: TextAlign.right,
              ),
            ),
          ],
        ),
      ]),
      group('Glass transparency', [
        Row(
          children: [
            t('Frosted', size: 15),
            Expanded(
              child: Slider(
                value: 1 - density,
                activeColor: accent,
                inactiveColor: edge,
                onChanged: (v) {
                  cfg['opacity'] = 1 - v;
                  refresh();
                },
                onChangeEnd: (_) => db.changed(),
              ),
            ),
            t('Clear', size: 15),
          ],
        ),
      ]),
      inset(
        row('Restore appearance', Icons.restart_alt_rounded, () {
          for (final key in [
            'palette',
            'hue',
            'dial',
            'scene',
            'opacity',
            'weather',
            'livingLake',
            'dynamicTheme',
            'theme',
          ]) {
            cfg[key] = defaults[key];
          }
          db.changed();
        }),
      ),
      gap(14),
    ]);
  }

  Future<void> audio() async {
    const presets = <String, Map<String, double>>{
      'Cabin': {'fire': .66, 'softRain': .32, 'thunder': .28},
      'Coast': {'ocean': .74, 'forest': .18},
      'Grove': {'forest': .72, 'softRain': .19, 'brownNoise': .14},
    };
    try {
      await sheet<void>('Ambient mixer', (ctx, update) {
        final levels = db.outputMix;
        void change(VoidCallback action) {
          update(action);
          db.audio();
          db.changed();
        }

        Widget volume(String key, String name, IconData symbol) {
          final enabled =
              key != 'tickVolume' || levels['mechanicalTick'] == true;
          final v = enabled
              ? (levels[key] as num).toDouble().clamp(0.0, 1.0)
              : 0.0;
          return Row(
            children: [
              Icon(symbol, color: v > 0 ? accent : muted, size: 21 * u),
              gap(8),
              SizedBox(width: 95 * u, child: t(name, size: 16, weight: 620)),
              Expanded(
                child: Slider(
                  value: v,
                  activeColor: accent,
                  inactiveColor: edge,
                  semanticFormatterCallback: (x) =>
                      '$name ${(x * 100).round()} percent',
                  onChanged: (x) {
                    update(() {
                      if (key != 'master') db.editBlend();
                      db.mix[key] = x;
                      if (key == 'tickVolume') db.mix['mechanicalTick'] = x > 0;
                    });
                    if ((db.running && db.focus) ||
                        db.monitor ||
                        db.sleepEnd != null)
                      db.audio();
                  },
                  onChangeEnd: (_) => db.changed(),
                ),
              ),
              SizedBox(
                width: 43 * u,
                child: t(
                  '${(v * 100).round()}%',
                  align: TextAlign.right,
                  size: 14,
                ),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            t(
              cfg['backgroundAudio']
                  ? 'Focus audio and sleep timers continue with the screen locked.'
                  : 'Sound pauses when you leave Cadence.',
              lines: null,
              size: 15,
              color: muted,
            ),
            toggle(
              'backgroundAudio',
              'Background audio',
              Icons.headphones_outlined,
              update,
            ),
            gap(8),
            row(
              'Follow wallpaper',
              Icons.surround_sound_rounded,
              () => change(() => cfg['soundFollow'] = !db.follow),
              detail: db.follow ? scenes[db.scene] : 'Manual mix',
              end: Switch(
                value: db.follow,
                activeTrackColor: night ? orange : pine,
                onChanged: (v) => change(() => cfg['soundFollow'] = v),
              ),
            ),
            if (db.follow)
              t(
                'Adjusting a channel switches to a custom mix.',
                size: 14,
                color: muted,
                lines: null,
              ),
            gap(12),
            Row(
              children: [
                for (final preset in presets.entries)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 3 * u),
                      child: lens(
                        tap(
                          SizedBox(
                            height: 41 * u,
                            child: Center(
                              child: t(preset.key, size: 16, weight: 700),
                            ),
                          ),
                          () {
                            change(() {
                              cfg['soundFollow'] = false;
                              final master = db.mix['master'];
                              db.mix
                                ..addAll(silent)
                                ..addAll(preset.value);
                              db.mix['master'] = master;
                            });
                          },
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            gap(6),
            ValueListenableBuilder<int?>(
              valueListenable: db.sleepStatus,
              builder: (_, end, child) => row(
                'Sleep timer',
                Icons.bedtime_outlined,
                () => sleepMenu(update),
                value: end == null
                    ? 'Off'
                    : DateFormat(
                        'HH:mm',
                      ).format(DateTime.fromMillisecondsSinceEpoch(end)),
              ),
            ),
            line(),
            volume('master', 'Master', Icons.volume_up_outlined),
            line(),
            for (final e in _channels.entries)
              volume(e.key, e.value.$1, e.value.$2),
            line(),
            gap(10),
            ListenableBuilder(
              listenable: db,
              builder: (_, child) {
                final live = db.running && db.focus;
                return Row(
                  children: [
                    if (db.sleepEnd != null)
                      Expanded(
                        child: pill("Cancel sleep timer", () {
                          db.setSleep(0);
                          update(() {});
                        }),
                      )
                    else if (!live || db.quiet)
                      Expanded(
                        child: pill(
                          db.monitor ? 'Stop listening' : 'Listen',
                          () {
                            change(() {
                              if (!db.follow &&
                                  !db.monitor &&
                                  !_channels.keys.any(
                                    (k) =>
                                        (k != 'tickVolume' ||
                                            db.mix['mechanicalTick']) &&
                                        db.mix[k] > 0,
                                  )) {
                                db.mix['softRain'] = .42;
                              }
                              if (live && db.quiet) {
                                db.mutedSession = null;
                              } else {
                                db.monitor = !db.monitor;
                              }
                            });
                          },
                          symbol: db.monitor
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      )
                    else
                      Expanded(
                        child: pill('Stop sound', () {
                          db.endSleep();
                          update(() {});
                        }),
                      ),
                    gap(9),
                    TextButton(
                      onPressed: () => change(() {
                        db.clearSleep();
                        cfg['soundFollow'] = false;
                        db.mix.addAll(silent);
                        db.monitor = false;
                      }),
                      child: t('Clear', color: accent, size: 17),
                    ),
                  ],
                );
              },
            ),
          ],
        );
      });
    } finally {
      db.monitor = false;
      if (mounted) {
        db.audio();
        db.save();
      }
    }
  }
}
