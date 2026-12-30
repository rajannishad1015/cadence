part of 'main.dart';

const chimes = {
  'bell': 'Studio Bell',
  'marimba': 'Warm Marimba',
  'chime': 'Harmonic Chime',
};

extension Options on Lake {
  Widget preferences() {
    final rowH = max(44.0, min(49 * u, h * .06));
    Widget section(String name, List<Widget> items) => panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          gap(2),
          heading(name),
          gap(4),
          for (final item in items) ...[
            if (item != items.first) line(),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: rowH),
              child: item,
            ),
          ],
        ],
      ),
    );
    return book([
      top('Settings', [
        icon(Icons.settings_outlined, advanced, 'Advanced settings'),
      ]),
      section('Timer', [
        row(
          'Strict Focus',
          Icons.lock_outline_rounded,
          () => go(14),
          detail: guardLabel,
        ),
        toggle('deepFocus', 'Deep Focus', Icons.shield_moon_outlined),
        toggle('haptics', 'Haptic feedback', Icons.vibration_rounded),
        for (final (k, name, sym, max) in [
          ('focusMinutes', 'Focus', Icons.timer_outlined, 120),
          ('shortBreakMinutes', 'Short break', Icons.coffee_outlined, 30),
          ('longBreakMinutes', 'Long break', Icons.nightlight_outlined, 60),
        ])
          row(name, sym, () => duration(k, name, max), value: "${cfg[k]} min"),
        toggle('autoStartBreaks', 'Auto-start breaks', Icons.sync),
      ]),
      section('Motion & performance', [
        row(
          'Weather',
          Icons.cloud_outlined,
          weatherMenu,
          value: weatherNames[cfg['weather']],
        ),
        row(
          'Performance',
          Icons.speed_rounded,
          performanceMenu,
          value: qualityNames[cfg['quality']],
        ),
        toggle('island', 'Dynamic Island', Icons.timer_outlined),
      ]),
      section('Sound & appearance', [
        row(
          'Personalize',
          Icons.palette_outlined,
          () => go(9),
          detail: '${scenes[cfg['scene']]} · ${dialOptions[cfg['dial']]}',
        ),
        row('Ambient mixer', Icons.graphic_eq_rounded, audio),
        toggle(
          'backgroundAudio',
          'Background audio',
          Icons.headphones_outlined,
        ),
        row(
          'Chime',
          Icons.music_note_outlined,
          soundSettings,
          value: chimes[cfg['chimeSound']],
        ),
        toggle(
          'desktopNotifications',
          'Live notifications',
          Icons.notifications_none,
        ),
        row('Home screen widget', Icons.widgets_outlined, () async {
          bool accepted = false;
          try {
            accepted = await bridge.invokeMethod<bool>('pinWidget') ?? false;
          } on PlatformException {
            accepted = false;
          }
          if (mounted && !accepted)
            message(
              'Long-press your home screen, choose Widgets, then Cadence timer.',
            );
        }, detail: 'Add timer controls'),
      ]),
      inset(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            gap(h < 715 ? 7 : 15),
            heading('Theme'),
            gap(4),
            t(
              'Wallpaper and glass follow your phone’s clock. Tap Day or Night for a fixed theme.',
              size: 15,
              color: muted,
              lines: null,
            ),
            toggle('dynamicTheme', 'Dynamic theme', Icons.schedule_rounded),
            if (automatic) dayGuide(),
            toggle('livingLake', 'Living wallpaper', Icons.waves_rounded),
            gap(12),
            Row(
              children: [
                for (final (key, name, asset) in [
                  ('light', 'Day', 'tasks'),
                  ('dark', 'Night', 'dusk'),
                ]) ...[
                  if (key == 'dark') gap(18),
                  Expanded(
                    child: tap(
                      Column(
                        children: [
                          Container(
                            height: min(108 * u, h * (h < 715 ? .115 : .138)),
                            decoration: BoxDecoration(
                              border: Border.all(color: edge),
                              borderRadius: BorderRadius.circular(13),
                              image: DecorationImage(
                                image: AssetImage('assets/$asset.webp'),
                                fit: BoxFit.fill,
                              ),
                            ),
                            alignment: Alignment.topRight,
                            child: !cfg['dynamicTheme'] && cfg['theme'] == key
                                ? Container(
                                    margin: EdgeInsets.all(9 * u),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: orange,
                                      border: Border.all(color: milk),
                                    ),
                                    child: Icon(
                                      Icons.check,
                                      color: milk,
                                      size: 27 * u,
                                    ),
                                  )
                                : null,
                          ),
                          gap(5),
                          t(name),
                        ],
                      ),
                      () {
                        cfg['dynamicTheme'] = false;
                        cfg['theme'] = key;
                        db.changed();
                      },
                    ),
                  ),
                ],
              ],
            ),
            gap(h < 715 ? 9 : 18),
            line(),
            gap(18),
            row('Backup & restore', Icons.inventory_2_outlined, backup),
            gap(10),
          ],
        ),
      ),
    ]);
  }

  Widget toggle(String key, String name, IconData sym, [StateSetter? update]) {
    Future<void> change(bool enabled) async {
      if (key == 'desktopNotifications' && enabled) {
        if (await bridge.invokeMethod<bool>('permission') != true) {
          if (mounted)
            message('Allow Cadence notifications in Android settings.');
          return;
        }
      }
      cfg[key] = enabled;
      db.haptic();
      db.changed(
        sync: key == 'desktopNotifications' || key == 'backgroundAudio',
      );
      update?.call(() {});
    }

    return row(
      name,
      sym,
      () => change(!cfg[key]),
      end: Switch(
        value: cfg[key],
        onChanged: change,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        activeTrackColor: night ? orange : muted,
        activeThumbColor: milk,
      ),
    );
  }

  void duration(String key, String label, int max) {
    int n = cfg[key];
    sheet(
      label,
      (c, update) => Column(
        children: [
          field(
            'Minutes · 1–$max',
            (v) => update(() => n = int.tryParse(v) ?? 0),
            initial: cfg[key].toString(),
            number: true,
            autofocus: true,
          ),
          gap(12),
          pill(
            'Save',
            n > 0 && n <= max
                ? () {
                    cfg[key] = n;
                    cfg['activePreset'] = 'custom';
                    if (!db.running && key == '${db.mode}Minutes')
                      db.setMode(db.mode);
                    db.changed();
                    Navigator.pop(c);
                  }
                : null,
          ),
        ],
      ),
    );
  }

  void advanced() {
    int interval = cfg['longBreakInterval'], goal = cfg['dailyGoalMinutes'];
    sheet(
      'Advanced settings',
      (c, update) => Column(
        children: [
          field(
            'Long break every (2–8 cycles)',
            (v) => update(() => interval = int.tryParse(v) ?? 0),
            initial: cfg['longBreakInterval'].toString(),
            number: true,
          ),
          field(
            'Daily goal (15–720 min)',
            (v) => update(() => goal = int.tryParse(v) ?? 0),
            initial: cfg['dailyGoalMinutes'].toString(),
            number: true,
          ),
          toggle(
            'autoStartFocus',
            'Auto-start focus',
            Icons.timer_outlined,
            update,
          ),
          toggle('autoAdvanceTasks', 'Auto-advance tasks', Icons.sync, update),
          gap(12),
          pill(
            'Done',
            interval >= 2 && interval <= 8 && goal >= 15 && goal <= 720
                ? () {
                    cfg['dailyGoalMinutes'] = goal;
                    cfg['longBreakInterval'] = interval;
                    db.cycles %= interval;
                    db.changed();
                    Navigator.pop(c);
                  }
                : null,
          ),
        ],
      ),
    );
  }

  void soundSettings() => sheet(
    'Chime',
    (c, update) => Column(
      children: [
        for (final chime in chimes.entries)
          row(
            chime.value,
            Icons.music_note_outlined,
            () {
              update(() => cfg['chimeSound'] = chime.key);
              db.changed();
              db.chime();
            },
            end: Icon(
              Icons.check,
              color: chime.key == cfg['chimeSound']
                  ? accent
                  : Colors.transparent,
            ),
          ),
        gap(18),
        t('Volume · ${(100 * cfg['chimeVolume']).round()}%'),
        Slider(
          value: (cfg['chimeVolume'] as num).toDouble(),
          onChanged: (v) => update(() => cfg['chimeVolume'] = v),
          onChangeEnd: (_) => db.changed(),
        ),
        row('Preview chime', Icons.volume_up_outlined, db.chime),
      ],
    ),
  );
  Future<void> export(String text, String type) async {
    try {
      final result = await bridge.invokeMethod('export', {
        'name': 'Cadence-${day(DateTime.now())}.$type',
        'data': text,
      });
      if (mounted && result != null) message('File saved.');
    } catch (e) {
      if (mounted) message('Unable to save this file.');
    }
  }

  void backup() => sheet(
    'Backup & restore',
    (c, _) => Column(
      children: [
        t(
          'Your data stays on this phone. Backups include your tasks, notes, history and settings.',
          lines: null,
          size: 16,
        ),
        gap(12),
        row('Export JSON backup', Icons.download, () {
          Navigator.pop(c);
          export(jsonEncode(db.data), 'json');
        }),
        row('Import backup', Icons.upload, () async {
          Navigator.pop(c);
          try {
            final raw = await bridge.invokeMethod<String>('import');
            if (raw == null || !mounted) return;
            if (!await confirm(
              'Restore backup?',
              'This replaces your current workspace and resets the timer.',
            ))
              return;
            await db.import(raw);
            filter = priority = calFilter = statsProject = query = '';
            if (mounted) message(db.warning ?? 'Backup restored.');
          } catch (e) {
            if (mounted)
              message('Unable to restore this backup. Check the file.');
          }
        }),
        line(),
        row('Clear all data', Icons.delete_outline, () async {
          Navigator.pop(c);
          if (await confirm(
            'Clear all data?',
            'This permanently removes local tasks, projects and session history. Export a backup first.',
          )) {
            await db.import('{"projects":[],"tasks":[],"sessions":[]}');
            filter = priority = calFilter = statsProject = query = '';
            refresh();
          }
        }, color: accent),
      ],
    ),
  );
  String csvField(Object? value) {
    String v = value?.toString() ?? '';
    if (RegExp(r'^[=+@\-]').hasMatch(v)) v = "'$v";
    return '"${v.replaceAll('"', '""')}"';
  }

  void exports(List<D> ss, int? days) => sheet(
    'Share analytics',
    (c, _) => Column(
      children: [
        t(
          '${days == null ? 'All time' : 'Last $days days'} · ${mins(minutes(ss))} · ${ss.length} sessions',
          lines: null,
        ),
        row('Export sessions as CSV', Icons.download, () {
          Navigator.pop(c);
          const keys = [
            'dateKey',
            'startedAt',
            'endedAt',
            'durationMinutes',
            'project',
            'taskTitle',
            'mode',
            'status',
            'focusRating',
            'interruptionTag',
            'note',
          ];
          export(
            [
              keys.join(','),
              for (final s in ss)
                keys
                    .map(
                      (k) => csvField(
                        k == 'project' ? db.project(s['projectId']) : s[k],
                      ),
                    )
                    .join(','),
            ].join('\r\n'),
            'csv',
          );
        }),
        row('Export review as Markdown', Icons.article_outlined, () {
          Navigator.pop(c);
          export(
            [
              '# Cadence · ${mins(minutes(ss))}',
              '${ss.length} sessions',
              '',
              for (final s in ss)
                "- ${s['dateKey']} · ${title(s)} · ${mins(s['durationMinutes'])}",
            ].join('\n'),
            'md',
          );
        }),
      ],
    ),
  );
  Widget history() {
    final names = projectNames;
    final sessions =
        db.sessions
            .where(
              (s) =>
                  work(s) &&
                  (query.isEmpty ||
                      [
                        title(s),
                        s['dateKey'],
                        names[s['projectId']],
                        s['note'],
                      ].join(' ').toLowerCase().contains(query)),
            )
            .toList()
          ..sort((a, b) => b['startedAt'].compareTo(a['startedAt']));
    return ListView.builder(
      padding: EdgeInsets.only(bottom: nav),
      itemCount: sessions.length + 2,
      itemBuilder: (c, i) {
        if (i == 0)
          return top('History', [
            icon(Icons.ios_share, () => exports(sessions, null), 'Export'),
            icon(Icons.add, () => logSession(DateTime.now()), 'Log session'),
          ]);
        if (i == 1)
          return inset(
            field('Search sessions', (s) {
              query = s.toLowerCase();
              refresh();
            }, initial: query),
          );
        final s = sessions[i - 2];
        return inset(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              gap(8),
              t(
                "${s['dateKey']} · ${db.project(s['projectId'])}",
                size: 14,
                color: muted,
              ),
              sessionRow(s),
            ],
          ),
        );
      },
    );
  }

  Widget achievements() {
    final ss = db.history.where((s) => s['status'] == 'completed');
    final sums = <String, int>{}, counts = <String, int>{};
    for (final s in db.history) {
      final k = s['dateKey'];
      sums[k] = (sums[k] ?? 0) + (s['durationMinutes'] as num).round();
      if (s['status'] == 'completed') counts[k] = (counts[k] ?? 0) + 1;
    }
    final longest = db.progress.longest;
    final best = counts.values.fold<int>(0, max);
    return book([
      top('Badges', []),
      inset(
        row(
          'Missions & themes',
          Icons.workspace_premium_outlined,
          () => go(10),
          detail: 'Daily and weekly challenges',
        ),
      ),
      gap(14),
      inset(heading('Achievements')),
      gap(12),
      for (final (label, amount, target, unit) in [
        (
          'First Step',
          ss.where((s) => (s['interruptionTag'] ?? '') == '').length,
          1,
          'uninterrupted session',
        ),
        (
          'Executionist',
          db.tasks.where((t) => t['completed']).length,
          5,
          'tasks',
        ),
        (
          'Wild Mint',
          db.progress.bestMinutes,
          45,
          'completed minutes in one day',
        ),
        ('Eight Strong', db.progress.bestWeek, 8, 'sessions in one week'),
        ('Iris', db.progress.bestWeekDays, 5, 'active days in one week'),
        ('Structured Mind', db.projects.length, 3, 'projects'),
        ('Daily Momentum', best, 5, 'sessions in a day'),
        ('Deep Flow Day', best, 8, 'sessions in a day'),
        (
          'Target Met',
          sums.values.fold<int>(0, max),
          cfg['dailyGoalMinutes'] as int,
          'minutes in a day',
        ),
        ('Three-Day Cadence', longest, 3, 'days'),
        ('Seven-Day Streak', longest, 7, 'days'),
        ('Monthly Ritual', longest, 30, 'days'),
        ('Quarter Century', ss.length, 25, 'sessions'),
        ('10 Hours Logged', minutes(db.history), 600, 'minutes'),
        ('50 Hours Logged', minutes(db.history), 3000, 'minutes'),
      ])
        inset(
          Column(
            children: [
              line(),
              gap(8),
              medalRow(label, amount, target, unit),
              gap(8),
            ],
          ),
        ),
    ]);
  }
}
